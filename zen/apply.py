#!/usr/bin/env python3
"""Apply (or export) Zen Browser keybindings, search bangs, and user.js.

Uses system liblz4.so.1 via ctypes to read/write Mozilla mozLz40 files with
no external Python package dependencies.
"""

from __future__ import annotations

import argparse
import configparser
import ctypes
import json
import os
import re
import shutil
import sqlite3
import struct
import subprocess
import sys
import tempfile
from datetime import datetime
from pathlib import Path

MOZLZ4_MAGIC = b"mozLz40\x00"
SUGGEST_URL_TYPE = "application/x-suggestions+json"
SCRIPT_DIR = Path(__file__).resolve().parent


def _load_liblz4() -> ctypes.CDLL:
    for name in ("liblz4.so.1", "liblz4.so"):
        try:
            lib = ctypes.CDLL(name)
            break
        except OSError:
            continue
    else:
        raise RuntimeError("Could not load liblz4.so.1; install the lz4 system package.")

    lib.LZ4_decompress_safe.argtypes = [
        ctypes.c_char_p,
        ctypes.c_char_p,
        ctypes.c_int,
        ctypes.c_int,
    ]
    lib.LZ4_decompress_safe.restype = ctypes.c_int

    lib.LZ4_compressBound.argtypes = [ctypes.c_int]
    lib.LZ4_compressBound.restype = ctypes.c_int

    lib.LZ4_compress_default.argtypes = [
        ctypes.c_char_p,
        ctypes.c_char_p,
        ctypes.c_int,
        ctypes.c_int,
    ]
    lib.LZ4_compress_default.restype = ctypes.c_int
    return lib


def read_mozlz4(path: Path) -> dict:
    raw = path.read_bytes()
    if not raw.startswith(MOZLZ4_MAGIC) or len(raw) < 12:
        raise ValueError(f"{path} is not a valid mozLz40 file")

    uncompressed_size = struct.unpack("<I", raw[8:12])[0]
    lib = _load_liblz4()
    buf = ctypes.create_string_buffer(uncompressed_size)
    n = lib.LZ4_decompress_safe(raw[12:], buf, len(raw) - 12, uncompressed_size)
    if n != uncompressed_size:
        raise RuntimeError(
            f"LZ4 decompression failed for {path}: expected {uncompressed_size} bytes, got {n}"
        )
    return json.loads(buf.raw[:n].decode("utf-8"))


def encode_mozlz4(data: dict) -> bytes:
    payload = json.dumps(data, ensure_ascii=False, separators=(",", ":")).encode("utf-8")
    lib = _load_liblz4()
    bound = lib.LZ4_compressBound(len(payload))
    dst = ctypes.create_string_buffer(bound)
    compressed_size = lib.LZ4_compress_default(payload, dst, len(payload), bound)
    if compressed_size <= 0:
        raise RuntimeError("LZ4 compression failed")

    encoded = MOZLZ4_MAGIC + struct.pack("<I", len(payload)) + dst.raw[:compressed_size]

    # Round-trip verify before touching disk
    verify_buf = ctypes.create_string_buffer(len(payload))
    n = lib.LZ4_decompress_safe(
        encoded[12:], verify_buf, len(encoded) - 12, len(payload)
    )
    if n != len(payload) or verify_buf.raw[:n] != payload:
        raise RuntimeError("LZ4 round-trip verification failed")

    return encoded


def find_zen_profile(zen_dir: Path = Path.home() / ".zen") -> Path:
    profiles_ini = zen_dir / "profiles.ini"
    if not profiles_ini.is_file():
        raise FileNotFoundError(f"Zen profiles.ini not found at {profiles_ini}")

    parser = configparser.RawConfigParser()
    parser.read(profiles_ini, encoding="utf-8")

    # Prefer [Install*] Default= (how Firefox/Zen picks the active profile)
    for section in parser.sections():
        if section.startswith("Install") and parser.has_option(section, "Default"):
            rel_path = parser.get(section, "Default").strip()
            candidate = zen_dir / rel_path
            if candidate.is_dir():
                return candidate

    # Fallback to [Profile*] with Default=1
    for section in parser.sections():
        if section.startswith("Profile") and parser.get(section, "Default", fallback="0") == "1":
            rel_path = parser.get(section, "Path").strip()
            is_rel = parser.get(section, "IsRelative", fallback="1") == "1"
            candidate = (zen_dir / rel_path) if is_rel else Path(rel_path)
            if candidate.is_dir():
                return candidate

    raise FileNotFoundError(f"Could not determine active Zen profile from {profiles_ini}")


def is_zen_running() -> bool:
    result = subprocess.run(
        ["pgrep", "-x", "zen-bin"],
        stdout=subprocess.DEVNULL,
        stderr=subprocess.DEVNULL,
        check=False,
    )
    return result.returncode == 0


def build_user_engine(spec: dict) -> dict:
    urls = [
        {
            "params": [],
            "rels": [],
            "template": spec["url"],
        }
    ]
    if spec.get("suggestUrl"):
        urls.append(
            {
                "params": [],
                "rels": [],
                "template": spec["suggestUrl"],
                "type": SUGGEST_URL_TYPE,
            }
        )

    return {
        "id": spec["id"],
        "_name": spec["name"],
        "_loadPath": "[user]",
        "_iconMapObj": None,
        "_metaData": {
            "alias": spec["alias"],
        },
        "_urls": urls,
        "_filePath": None,
        "_definedAliases": spec.get("extraAliases", []),
    }


def merge_search_bangs(search_data: dict, bangs_cfg: dict) -> tuple[dict, int, int]:
    builtin_aliases: dict[str, str] = bangs_cfg.get("builtinAliases", {})
    custom_specs: list[dict] = bangs_cfg.get("customEngines", [])
    managed_ids = {spec["id"] for spec in custom_specs}
    managed_names = {spec["name"] for spec in custom_specs}

    existing_engines: list[dict] = search_data.get("engines", [])
    kept_engines: list[dict] = []
    builtin_updated = 0

    for engine in existing_engines:
        # Drop previously managed custom engines so we re-insert updated versions cleanly
        if engine.get("_loadPath") == "[user]" and (
            engine.get("id") in managed_ids or engine.get("_name") in managed_names
        ):
            continue

        engine_copy = json.loads(json.dumps(engine))
        engine_id = engine_copy.get("id")
        if engine_id in builtin_aliases:
            meta = engine_copy.setdefault("_metaData", {})
            meta["alias"] = builtin_aliases[engine_id]
            builtin_updated += 1

        kept_engines.append(engine_copy)

    for spec in custom_specs:
        kept_engines.append(build_user_engine(spec))

    merged = dict(search_data)
    merged["engines"] = kept_engines
    return merged, builtin_updated, len(custom_specs)


OMARCHY_ZEN_SYNC_CSS = (
    Path.home() / ".local/state/omarchy-zen-sync/zen-userchrome.css"
)
OMARCHY_ZEN_SYNC_BACKUP_SENTINEL = "userChrome.css.pre-omarchy-zen-sync"


def atomic_write(target: Path, content: bytes) -> None:
    target.parent.mkdir(parents=True, exist_ok=True)
    fd, tmp_name = tempfile.mkstemp(prefix=f".{target.name}.", dir=target.parent)
    try:
        with os.fdopen(fd, "wb") as f:
            f.write(content)
        os.chmod(tmp_name, 0o644)
        os.replace(tmp_name, target)
    except Exception:
        try:
            os.unlink(tmp_name)
        except OSError:
            pass
        raise


def atomic_symlink(link_path: Path, target: Path) -> None:
    link_path.parent.mkdir(parents=True, exist_ok=True)
    if link_path.is_symlink() and os.readlink(link_path) == str(target):
        return
    tmp_link = link_path.parent / f".{link_path.name}.tmp.{os.getpid()}"
    try:
        if tmp_link.exists() or tmp_link.is_symlink():
            tmp_link.unlink()
        os.symlink(target, tmp_link)
        os.replace(tmp_link, link_path)
    except Exception:
        try:
            tmp_link.unlink()
        except OSError:
            pass
        raise


def backup_files(profile: Path, rel_paths: list[str]) -> Path | None:
    existing = [
        (rel, profile / rel)
        for rel in rel_paths
        if (profile / rel).is_file() or (profile / rel).is_symlink()
    ]
    if not existing:
        return None
    stamp = datetime.now().strftime("%Y%m%d-%H%M%S")
    backup_dir = profile / ".zen-config-backups" / stamp
    for rel, src in existing:
        dst = backup_dir / rel
        dst.parent.mkdir(parents=True, exist_ok=True)
        if src.is_symlink():
            os.symlink(os.readlink(src), dst)
        else:
            shutil.copy2(src, dst)
    return backup_dir


STARTPAGE_STATE_DIR = Path.home() / ".local/state/omarchy-zen-startpage"
STARTPAGE_EXT_ID = "omarchy-startpage@zen.local"
OMARCHY_THEME_HOOK_DIR = Path.home() / ".config/omarchy/hooks/theme-set.d"
OMARCHY_THEME_HOOK_PATH = OMARCHY_THEME_HOOK_DIR / "85-omarchy-zen-startpage.sh"
SYSTEMD_USER_DIR = Path.home() / ".config/systemd/user"
BG_PATH_UNIT = SYSTEMD_USER_DIR / "omarchy-zen-startpage-bg.path"
BG_SERVICE_UNIT = SYSTEMD_USER_DIR / "omarchy-zen-startpage-bg.service"

SYNC_BG_SCRIPT = r"""#!/usr/bin/env bash
# Sync active Omarchy desktop background into ~/.local/state/omarchy-zen-startpage/background
set -euo pipefail

OUT_DIR="${HOME}/.local/state/omarchy-zen-startpage"
mkdir -p "${OUT_DIR}"

SRC=""
for candidate in \
  "${HOME}/.local/state/omarchy/current/background" \
  "${HOME}/.config/omarchy/current/background"
do
  if [[ -e "${candidate}" ]]; then
    SRC="$(readlink -f "${candidate}" || true)"
    if [[ -n "${SRC}" && -f "${SRC}" ]]; then
      break
    fi
    SRC=""
  fi
done

[[ -n "${SRC}" ]] || exit 0

STAT_STR="$(stat -c '%i:%s:%Y' "${SRC}" 2>/dev/null || echo '0:0:0')"
REV="$(printf '%s|%s' "${SRC}" "${STAT_STR}" | sha256sum | cut -c1-12)"

update_theme_bg_var() {
  local rev="$1"
  local theme_css="${OUT_DIR}/theme.css"
  [[ -f "${theme_css}" ]] || return 0
  local bg_line="  --om-bg-image: url(\"./background?v=${rev}\");"
  local tmp
  tmp="$(mktemp "${OUT_DIR}/.theme.css.XXXXXX")"
  if grep -q -- '--om-bg-image:' "${theme_css}"; then
    sed "s|.*--om-bg-image:.*|${bg_line}|" "${theme_css}" > "${tmp}"
  else
    awk -v line="${bg_line}" '
      /^}$/ && !done { print line; done=1 }
      { print }
    ' "${theme_css}" > "${tmp}"
  fi
  chmod 644 "${tmp}"
  mv "${tmp}" "${theme_css}"
}

if [[ -f "${OUT_DIR}/background" && -f "${OUT_DIR}/.bg-rev" ]] && \
   [[ "$(cat "${OUT_DIR}/.bg-rev" 2>/dev/null || true)" == "${REV}" ]]; then
  if [[ -f "${OUT_DIR}/theme.css" ]] && ! grep -q "background?v=${REV}" "${OUT_DIR}/theme.css"; then
    update_theme_bg_var "${REV}"
  fi
  exit 0
fi

TMP_BG="$(mktemp "${OUT_DIR}/.background.XXXXXX")"
cleanup() {
  rm -f "${TMP_BG}"
}
trap cleanup EXIT

case "${SRC,,}" in
  *.mp4|*.webm|*.mkv|*.mov|*.avi|*.m4v)
    if command -v ffmpeg >/dev/null 2>&1; then
      ffmpeg -y -v error -i "${SRC}" -frames:v 1 -f image2 -vcodec mjpeg -q:v 3 "${TMP_BG}"
    else
      exit 0
    fi
    ;;
  *)
    cp -L "${SRC}" "${TMP_BG}"
    ;;
esac

chmod 644 "${TMP_BG}"
mv -f "${TMP_BG}" "${OUT_DIR}/background"
trap - EXIT

TMP_REV="$(mktemp "${OUT_DIR}/.bg-rev.XXXXXX")"
printf '%s\n' "${REV}" > "${TMP_REV}"
chmod 644 "${TMP_REV}"
mv -f "${TMP_REV}" "${OUT_DIR}/.bg-rev"

update_theme_bg_var "${REV}"
"""

BG_PATH_UNIT_CONTENT = """[Unit]
Description=Watch Omarchy desktop background for Zen startpage

[Path]
PathChanged=%h/.local/state/omarchy/current/background
PathChanged=%h/.local/state/omarchy/current

[Install]
WantedBy=default.target
"""

BG_SERVICE_UNIT_CONTENT = """[Unit]
Description=Sync Omarchy desktop background into Zen startpage

[Service]
Type=oneshot
ExecStart=%h/.local/state/omarchy-zen-startpage/sync-bg.sh
"""

THEME_HOOK_SCRIPT = """#!/usr/bin/env bash
# Sync active Omarchy theme colors and background into ~/.local/state/omarchy-zen-startpage/
set -euo pipefail

OUT_DIR="${HOME}/.local/state/omarchy-zen-startpage"
[[ -d "${OUT_DIR}" ]] || exit 0

if command -v omarchy-theme-color >/dev/null 2>&1; then
  declare -A C=()
  while IFS=$'\\t' read -r k v; do
    [[ -n "${k}" && -n "${v}" ]] && C["${k}"]="${v}"
  done < <(omarchy-theme-color --all)

  mode="${C[mode]:-dark}"
  bg_rev=""
  [[ -f "${OUT_DIR}/.bg-rev" ]] && bg_rev="$(tr -d '[:space:]' < "${OUT_DIR}/.bg-rev" 2>/dev/null || true)"
  bg_url='./background'
  [[ -n "${bg_rev}" ]] && bg_url="./background?v=${bg_rev}"

  tmp="$(mktemp "${OUT_DIR}/.theme.css.XXXXXX")"
  cat > "${tmp}" <<EOF
/* Auto-synced from Omarchy theme */
:root {
  color-scheme: ${mode};
  --om-bg: ${C[background]:-#2d353b};
  --om-bg-dark: ${C[dark_background]:-#21272c};
  --om-bg-darker: ${C[darker_background]:-#181d20};
  --om-bg-light: ${C[lighter_background]:-#343f44};
  --om-selection: ${C[selection]:-#3d484d};
  --om-fg: ${C[foreground]:-#d3c6aa};
  --om-fg-muted: ${C[light_foreground]:-#9da9a0};
  --om-fg-dim: ${C[dark_foreground]:-#4f585e};
  --om-accent: ${C[accent]:-#7fbbb3};
  --om-red: ${C[red]:-#e67e80};
  --om-green: ${C[green]:-#a7c080};
  --om-yellow: ${C[yellow]:-#dbbc7f};
  --om-blue: ${C[blue]:-#7fbbb3};
  --om-magenta: ${C[magenta]:-#d699b6};
  --om-cyan: ${C[cyan]:-#83c092};
  --om-orange: ${C[orange]:-#e09d7f};
  --om-bg-image: url("${bg_url}");
}
EOF
  chmod 644 "${tmp}"
  mv "${tmp}" "${OUT_DIR}/theme.css"
fi

if [[ -x "${OUT_DIR}/sync-bg.sh" ]]; then
  "${OUT_DIR}/sync-bg.sh" >/dev/null 2>&1 || true
fi
"""


def read_bg_rev() -> str:
    rev_file = STARTPAGE_STATE_DIR / ".bg-rev"
    if rev_file.is_file():
        return rev_file.read_text(encoding="utf-8", errors="ignore").strip()
    return ""


def install_and_run_bg_sync(enable_systemd: bool = True) -> None:
    STARTPAGE_STATE_DIR.mkdir(parents=True, exist_ok=True)
    sync_script = STARTPAGE_STATE_DIR / "sync-bg.sh"
    atomic_write(sync_script, SYNC_BG_SCRIPT.encode("utf-8"))
    os.chmod(sync_script, 0o755)
    subprocess.run([str(sync_script)], check=False)

    if enable_systemd and shutil.which("systemctl") is not None:
        SYSTEMD_USER_DIR.mkdir(parents=True, exist_ok=True)
        atomic_write(BG_PATH_UNIT, BG_PATH_UNIT_CONTENT.encode("utf-8"))
        atomic_write(BG_SERVICE_UNIT, BG_SERVICE_UNIT_CONTENT.encode("utf-8"))
        subprocess.run(
            ["systemctl", "--user", "daemon-reload"],
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
            check=False,
        )
        subprocess.run(
            ["systemctl", "--user", "enable", "--now", BG_PATH_UNIT.name],
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
            check=False,
        )


def render_startpage_theme_css(fallback_path: Path) -> bytes:
    bg_rev = read_bg_rev()
    bg_url = f"./background?v={bg_rev}" if bg_rev else "./background"

    if shutil.which("omarchy-theme-color") is None:
        return fallback_path.read_bytes()

    proc = subprocess.run(
        ["omarchy-theme-color", "--all"],
        stdout=subprocess.PIPE,
        stderr=subprocess.DEVNULL,
        text=True,
        check=False,
    )
    if proc.returncode != 0 or not proc.stdout.strip():
        return fallback_path.read_bytes()

    colors: dict[str, str] = {}
    for line in proc.stdout.splitlines():
        k, sep, v = line.partition("\t")
        if sep and k and v:
            colors[k.strip()] = v.strip()

    if "background" not in colors or "foreground" not in colors:
        return fallback_path.read_bytes()

    css = f"""/* Auto-synced from Omarchy theme via zen/apply.py */
:root {{
  color-scheme: {colors.get("mode", "dark")};
  --om-bg: {colors.get("background", "#2d353b")};
  --om-bg-dark: {colors.get("dark_background", "#21272c")};
  --om-bg-darker: {colors.get("darker_background", "#181d20")};
  --om-bg-light: {colors.get("lighter_background", "#343f44")};
  --om-selection: {colors.get("selection", "#3d484d")};
  --om-fg: {colors.get("foreground", "#d3c6aa")};
  --om-fg-muted: {colors.get("light_foreground", "#9da9a0")};
  --om-fg-dim: {colors.get("dark_foreground", "#4f585e")};
  --om-accent: {colors.get("accent", "#7fbbb3")};
  --om-red: {colors.get("red", "#e67e80")};
  --om-green: {colors.get("green", "#a7c080")};
  --om-yellow: {colors.get("yellow", "#dbbc7f")};
  --om-blue: {colors.get("blue", "#7fbbb3")};
  --om-magenta: {colors.get("magenta", "#d699b6")};
  --om-cyan: {colors.get("cyan", "#83c092")};
  --om-orange: {colors.get("orange", "#e09d7f")};
  --om-bg-image: url("{bg_url}");
}}
"""
    return css.encode("utf-8")


def build_userchrome_wrapper(has_omarchy_sync: bool) -> bytes:
    lines = [
        "/* Managed by omarchy-dots zen/apply.py",
        " * Preserves live omarchy-zen-sync colors while layering opaque UI polish. */",
        "",
    ]
    if has_omarchy_sync:
        lines.append('@import url("./omarchy-zen-sync.css");')
    lines.append('@import url("./zen-polish.css");')
    lines.append("")
    return "\n".join(lines).encode("utf-8")


def get_startpage_extension_uuid(profile: Path) -> str | None:
    prefs_file = profile / "prefs.js"
    if not prefs_file.is_file():
        return None
    try:
        text = prefs_file.read_text(encoding="utf-8", errors="ignore")
        match = re.search(
            r'user_pref\("extensions\.webextensions\.uuids",\s*"((?:\\.|[^"\\])*)"\);',
            text,
        )
        if not match:
            return None
        raw_json = json.loads(f'"{match.group(1)}"')
        uuids = json.loads(raw_json)
        uuid = uuids.get(STARTPAGE_EXT_ID)
        return uuid if isinstance(uuid, str) and uuid else None
    except Exception:
        return None


def build_user_js(base_user_js: str, startpage_index: Path, profile: Path) -> bytes:
    ext_uuid = get_startpage_extension_uuid(profile)
    if ext_uuid:
        homepage_uri = f"moz-extension://{ext_uuid}/index.html"
    else:
        homepage_uri = startpage_index.resolve().as_uri()
    download_dir_json = json.dumps(str(Path.home() / "junk"))
    content = base_user_js.rstrip() + "\n\n"
    content += (
        "// Machine-local homepage & download path (generated by zen/apply.py)\n"
        f'user_pref("browser.startup.homepage", "{homepage_uri}");\n'
        f'user_pref("browser.download.dir", {download_dir_json});\n'
        f'user_pref("browser.download.lastDir", {download_dir_json});\n'
    )
    return content.encode("utf-8")


def build_bookmarks_seed_js(profile: Path) -> bytes:
    """Snapshot real Zen bookmarks & pinned tabs for file:// homepage fallback."""
    seed: dict = {
        "pins": [],
        "folders": [{"id": "toolbar", "title": "Bookmarks Bar", "items": []}],
        "history": [],
    }

    # 1. Read Zen pinned / essential tabs from session backups if present
    seen_urls: set[str] = set()
    for rel in ("sessionstore-backups/recovery.jsonlz4", "zen-sessions.jsonlz4"):
        sessions_file = profile / rel
        if not sessions_file.is_file():
            continue
        try:
            session = read_mozlz4(sessions_file)
            all_tabs = list(session.get("tabs", []))
            for win in session.get("windows", []):
                all_tabs.extend(win.get("tabs", []))
            for tab in all_tabs:
                if not (tab.get("pinned") or tab.get("zenEssential")):
                    continue
                entries = tab.get("entries") or []
                if not entries:
                    continue
                last = entries[-1]
                url = last.get("url") or ""
                title = (last.get("title") or url).strip()
                if url.startswith(("http://", "https://")) and url not in seen_urls:
                    seen_urls.add(url)
                    seed["pins"].append({"title": title, "url": url})
        except Exception:
            pass

    # 2. Read Zen bookmarks & top history via temp copy of places.sqlite (safe while Zen runs)
    places_db = profile / "places.sqlite"
    if places_db.is_file():
        tmp_dir: str | None = None
        try:
            tmp_dir = tempfile.mkdtemp(prefix="zen-places-")
            tmp_db = Path(tmp_dir) / "places.sqlite"
            shutil.copy2(places_db, tmp_db)
            for suffix in ("-wal", "-shm"):
                sibling = profile / f"places.sqlite{suffix}"
                if sibling.is_file():
                    shutil.copy2(sibling, Path(tmp_dir) / f"places.sqlite{suffix}")
            con = sqlite3.connect(str(tmp_db))
            try:
                rows = con.execute(
                    """
                    SELECT b.id, b.type, b.parent, b.title, b.guid, p.url
                    FROM moz_bookmarks b
                    LEFT JOIN moz_places p ON b.fk = p.id
                    ORDER BY b.parent, b.position
                    """
                ).fetchall()
                history_rows = con.execute(
                    """
                    SELECT url, title, visit_count, typed, last_visit_date
                    FROM moz_places
                    WHERE hidden = 0
                      AND visit_count > 0
                      AND (url LIKE 'https://%' OR url LIKE 'http://%')
                    ORDER BY frecency DESC, visit_count DESC
                    LIMIT 250
                    """
                ).fetchall()
            finally:
                con.close()

            by_parent: dict[int, list] = {}
            guid_to_id: dict[str, int] = {}
            for row in rows:
                bid, btype, parent, title, guid, url = row
                by_parent.setdefault(parent, []).append(row)
                if guid:
                    guid_to_id[guid] = bid

            def collect_items(folder_id: int | None) -> list[dict]:
                if folder_id is None:
                    return []
                out = []
                for _, btype, _, title, _, url in by_parent.get(folder_id, []):
                    if btype == 1 and url and url.startswith(("http://", "https://")):
                        out.append({"title": (title or url).strip(), "url": url})
                return out

            toolbar_id = guid_to_id.get("toolbar_____")
            menu_id = guid_to_id.get("menu________")
            unfiled_id = guid_to_id.get("unfiled_____")

            folders = [
                {
                    "id": "toolbar",
                    "title": "Bookmarks Bar",
                    "items": collect_items(toolbar_id),
                }
            ]

            for parent_id in (toolbar_id, menu_id, unfiled_id):
                if parent_id is None:
                    continue
                for cid, btype, _, title, guid, _ in by_parent.get(parent_id, []):
                    if btype == 2 and (title or "").strip() != "Mozilla Firefox":
                        items = collect_items(cid)
                        if items:
                            folders.append(
                                {
                                    "id": guid or str(cid),
                                    "title": (title or "Folder").strip(),
                                    "items": items,
                                }
                            )

            loose = collect_items(menu_id) + collect_items(unfiled_id)
            if loose:
                folders.append({"id": "saved", "title": "Saved", "items": loose})

            seed["folders"] = folders
            seed["history"] = [
                {
                    "url": h_url,
                    "title": (h_title or "").strip(),
                    "visitCount": int(h_visits or 1),
                    "typedCount": int(h_typed or 0),
                    "lastVisitTime": int((h_last or 0) // 1000),
                }
                for h_url, h_title, h_visits, h_typed, h_last in history_rows
                if h_url
            ]
        except Exception:
            pass
        finally:
            if tmp_dir:
                shutil.rmtree(tmp_dir, ignore_errors=True)

    payload = json.dumps(seed, ensure_ascii=False)
    return f"window.OMARCHY_ZEN_SEED = {payload};\n".encode("utf-8")


def apply_config(profile: Path, dry_run: bool = False) -> None:
    custom_keys_src = SCRIPT_DIR / "customKeys.json"
    search_bangs_src = SCRIPT_DIR / "search-bangs.json"
    user_js_src = SCRIPT_DIR / "user.js"
    polish_css_src = SCRIPT_DIR / "chrome/zen-polish.css"
    user_content_src = SCRIPT_DIR / "chrome/userContent.css"
    startpage_src_dir = SCRIPT_DIR / "startpage"

    custom_keys = json.loads(custom_keys_src.read_text(encoding="utf-8"))
    bangs_cfg = json.loads(search_bangs_src.read_text(encoding="utf-8"))
    user_js_bytes = build_user_js(
        user_js_src.read_text(encoding="utf-8"),
        STARTPAGE_STATE_DIR / "index.html",
        profile,
    )
    polish_css_bytes = polish_css_src.read_bytes()
    user_content_bytes = user_content_src.read_bytes()
    startpage_theme_bytes = render_startpage_theme_css(startpage_src_dir / "theme.css")

    has_omarchy_sync = OMARCHY_ZEN_SYNC_CSS.is_file()
    userchrome_bytes = build_userchrome_wrapper(has_omarchy_sync)

    search_file = profile / "search.json.mozlz4"
    if not search_file.is_file():
        raise FileNotFoundError(
            f"{search_file} not found; launch Zen once first so it initializes search settings."
        )

    current_search = read_mozlz4(search_file)
    merged_search, builtin_count, custom_count = merge_search_bangs(
        current_search, bangs_cfg
    )
    encoded_search = encode_mozlz4(merged_search)
    encoded_keys = (
        json.dumps(custom_keys, indent=2, ensure_ascii=False) + "\n"
    ).encode("utf-8")

    print(f"Target Zen profile: {profile}")
    print(f"  customKeys.json:        {len(custom_keys)} shortcut entries")
    print(
        f"  search.json.mozlz4:     {builtin_count} built-in aliases + {custom_count} custom bangs "
        f"({len(merged_search['engines'])} total engines)"
    )
    print(f"  user.js:                {len(user_js_bytes)} bytes")
    print(
        f"  chrome/userChrome.css:  imports "
        f"{'omarchy-zen-sync.css + ' if has_omarchy_sync else ''}zen-polish.css"
    )
    print(f"  chrome/zen-polish.css:  {len(polish_css_bytes)} bytes")
    print(f"  chrome/userContent.css: {len(user_content_bytes)} bytes")
    print(f"  startpage:              {STARTPAGE_STATE_DIR} (ext {STARTPAGE_EXT_ID})")

    if dry_run:
        print("Dry run complete; no files modified.")
        return

    backup_dir = backup_files(
        profile,
        [
            "customKeys.json",
            "search.json.mozlz4",
            "user.js",
            "chrome/userChrome.css",
            "chrome/userContent.css",
            "chrome/zen-polish.css",
            f"extensions/{STARTPAGE_EXT_ID}",
        ],
    )
    if backup_dir:
        print(f"Backed up existing files to: {backup_dir}")

    (Path.home() / "junk").mkdir(parents=True, exist_ok=True)
    atomic_write(profile / "customKeys.json", encoded_keys)
    atomic_write(search_file, encoded_search)
    atomic_write(profile / "user.js", user_js_bytes)

    chrome_dir = profile / "chrome"
    chrome_dir.mkdir(parents=True, exist_ok=True)
    if has_omarchy_sync:
        atomic_symlink(chrome_dir / "omarchy-zen-sync.css", OMARCHY_ZEN_SYNC_CSS)
        # Ensure omarchy-zen-sync's backup sentinel exists so sync.py keeps updating
        # zen-userchrome.css without overwriting our @import wrapper on theme change.
        sentinel = chrome_dir / OMARCHY_ZEN_SYNC_BACKUP_SENTINEL
        if not sentinel.exists() and not sentinel.is_symlink():
            sentinel.write_text(
                "/* Sentinel preserving omarchy-dots userChrome.css wrapper */\n",
                encoding="utf-8",
            )
    atomic_write(chrome_dir / "zen-polish.css", polish_css_bytes)
    atomic_write(chrome_dir / "userContent.css", user_content_bytes)
    atomic_write(chrome_dir / "userChrome.css", userchrome_bytes)

    # Deploy startpage bundle + local fonts + live theme.css + Zen extension pointer
    STARTPAGE_STATE_DIR.mkdir(parents=True, exist_ok=True)
    for filename in ("manifest.json", "index.html", "startpage.css", "startpage.js"):
        atomic_write(
            STARTPAGE_STATE_DIR / filename,
            (startpage_src_dir / filename).read_bytes(),
        )
    fonts_src = startpage_src_dir / "fonts"
    if fonts_src.is_dir():
        fonts_dst = STARTPAGE_STATE_DIR / "fonts"
        fonts_dst.mkdir(parents=True, exist_ok=True)
        for font_file in fonts_src.iterdir():
            if font_file.is_file():
                atomic_write(fonts_dst / font_file.name, font_file.read_bytes())
    atomic_write(STARTPAGE_STATE_DIR / "theme.css", startpage_theme_bytes)
    install_and_run_bg_sync(enable_systemd=True)
    atomic_write(
        STARTPAGE_STATE_DIR / "bookmarks-seed.js",
        build_bookmarks_seed_js(profile),
    )

    ext_pointer = profile / "extensions" / STARTPAGE_EXT_ID
    atomic_write(ext_pointer, (str(STARTPAGE_STATE_DIR.resolve()) + "\n").encode("utf-8"))

    if OMARCHY_THEME_HOOK_DIR.is_dir():
        atomic_write(OMARCHY_THEME_HOOK_PATH, THEME_HOOK_SCRIPT.encode("utf-8"))
        os.chmod(OMARCHY_THEME_HOOK_PATH, 0o755)
        print(f"Installed Omarchy theme hook: {OMARCHY_THEME_HOOK_PATH}")

    print("Applied Zen configuration successfully.")

    if is_zen_running():
        print(
            "Note: Zen Browser is currently running. Restart Zen to load the updated "
            "startpage, styles, preferences, keybindings, and search bangs."
        )


def export_config(profile: Path) -> None:
    src_keys = profile / "customKeys.json"
    if src_keys.is_file():
        parsed = json.loads(src_keys.read_text(encoding="utf-8"))
        (SCRIPT_DIR / "customKeys.json").write_text(
            json.dumps(parsed, indent=2, ensure_ascii=False) + "\n", encoding="utf-8"
        )
        print(f"Exported customKeys.json from {profile}")

    src_user_js = profile / "user.js"
    if src_user_js.is_file():
        shutil.copy2(src_user_js, SCRIPT_DIR / "user.js")
        print(f"Exported user.js from {profile}")


def main() -> int:
    parser = argparse.ArgumentParser(description="Apply or export Zen Browser configs.")
    parser.add_argument(
        "--profile",
        type=Path,
        default=None,
        help="Path to Zen profile directory (defaults to active profile in ~/.zen/profiles.ini).",
    )
    parser.add_argument(
        "--dry-run",
        action="store_true",
        help="Validate and preview changes without modifying the profile.",
    )
    parser.add_argument(
        "--export",
        action="store_true",
        help="Export customKeys.json and user.js from the Zen profile back into this directory.",
    )
    parser.add_argument(
        "--sync-theme",
        action="store_true",
        help="Only refresh ~/.local/state/omarchy-zen-startpage/theme.css and background from Omarchy.",
    )
    args = parser.parse_args()

    if args.sync_theme:
        STARTPAGE_STATE_DIR.mkdir(parents=True, exist_ok=True)
        css = render_startpage_theme_css(SCRIPT_DIR / "startpage/theme.css")
        atomic_write(STARTPAGE_STATE_DIR / "theme.css", css)
        install_and_run_bg_sync(enable_systemd=False)
        print(f"Synced startpage theme & background to {STARTPAGE_STATE_DIR}")
        return 0

    profile = args.profile.expanduser().resolve() if args.profile else find_zen_profile()
    if not profile.is_dir():
        print(f"Error: Zen profile directory does not exist: {profile}", file=sys.stderr)
        return 1

    if args.export:
        export_config(profile)
    else:
        apply_config(profile, dry_run=args.dry_run)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
