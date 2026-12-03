(() => {
  "use strict";

  const STORAGE_KEYS = {
    pins: "omarchy_zen_pins_v3",
    bookmarks: "omarchy_zen_bookmarks_v2",
    engine: "omarchy_zen_engine_v2",
  };

  const DEFAULT_ENGINES = [
    { id: "google", name: "Google", url: "https://www.google.com/search?q={q}" },
    { id: "ddg", name: "DuckDuckGo", url: "https://duckduckgo.com/?q={q}" },
    { id: "perplexity", name: "Perplexity", url: "https://www.perplexity.ai/search?q={q}" },
  ];

  // Quietly mirrors zen/search-bangs.json so bangs work identically in the search capsule
  const BANGS = [
    ["!g", "Google", "https://www.google.com/search?q={q}"],
    ["!ddg", "DuckDuckGo", "https://duckduckgo.com/?q={q}"],
    ["!w", "Wikipedia", "https://en.wikipedia.org/w/index.php?search={q}"],
    ["!p", "Perplexity", "https://www.perplexity.ai/search?q={q}"],
    ["!b", "Bing", "https://www.bing.com/search?q={q}"],
    ["!yt", "YouTube", "https://www.youtube.com/results?search_query={q}"],
    ["!ytm", "YouTube Music", "https://music.youtube.com/search?q={q}"],
    ["!gh", "GitHub", "https://github.com/search?q={q}&type=repositories"],
    ["!ghcode", "GitHub Code", "https://github.com/search?q={q}&type=code"],
    ["!r", "Reddit", "https://www.reddit.com/search/?q={q}"],
    ["!aw", "Arch Wiki", "https://wiki.archlinux.org/index.php?search={q}"],
    ["!aur", "AUR", "https://aur.archlinux.org/packages?K={q}"],
    ["!arch", "Arch Packages", "https://archlinux.org/packages/?q={q}"],
    ["!so", "Stack Overflow", "https://stackoverflow.com/search?q={q}"],
    ["!mdn", "MDN", "https://developer.mozilla.org/en-US/search?q={q}"],
    ["!npm", "npm", "https://www.npmjs.com/search?q={q}"],
    ["!pypi", "PyPI", "https://pypi.org/search/?q={q}"],
    ["!crates", "crates.io", "https://crates.io/search?q={q}"],
    ["!maps", "Maps", "https://www.google.com/maps/search/{q}"],
    ["!gi", "Images", "https://www.google.com/search?tbm=isch&q={q}"],
    ["!tr", "Translate", "https://translate.google.com/?sl=auto&tl=en&text={q}&op=translate"],
    ["!scholar", "Scholar", "https://scholar.google.com/scholar?q={q}"],
    ["!amz", "Amazon", "https://www.amazon.com/s?k={q}"],
    ["!x", "X", "https://x.com/search?q={q}"],
    ["!gpt", "ChatGPT", "https://chatgpt.com/?q={q}"],
    ["!claude", "Claude", "https://claude.ai/new?q={q}"],
    ["!imdb", "IMDb", "https://www.imdb.com/find/?q={q}"],
  ];

  const BANG_MAP = new Map(BANGS.map(([key, name, url]) => [key, { key, name, url }]));

  const PALETTE_TINTS = [
    "var(--om-accent)",
    "var(--om-green)",
    "var(--om-yellow)",
    "var(--om-magenta)",
    "var(--om-cyan)",
    "var(--om-orange)",
  ];

  // Minimal monochrome SVG marks (inherited theme tint, 100% offline & cohesive)
  const SVG_NS = "http://www.w3.org/2000/svg";
  const ICON_PATHS = {
    github: [
      "M9 19c-4.3 1.4-4.3-2.5-6-3m12 5v-3.5c0-1 .1-1.4-.5-2 2.8-.3 5.5-1.4 5.5-6a4.6 4.6 0 0 0-1.3-3.2 4.2 4.2 0 0 0-.1-3.2s-1.1-.3-3.5 1.3a12.3 12.3 0 0 0-6.2 0C6.5 2.8 5.4 3.1 5.4 3.1a4.2 4.2 0 0 0-.1 3.2A4.6 4.6 0 0 0 4 9.5c0 4.6 2.7 5.7 5.5 6-.6.6-.6 1.2-.5 2V21",
    ],
    youtube: [
      "M2.5 17a24.1 24.1 0 0 1 0-10 2 2 0 0 1 1.4-1.4 49.6 49.6 0 0 1 16.2 0A2 2 0 0 1 21.5 7a24.1 24.1 0 0 1 0 10 2 2 0 0 1-1.4 1.4 49.5 49.5 0 0 1-16.2 0A2 2 0 0 1 2.5 17",
      "m10 15 5-3-5-3z",
    ],
    mail: [
      "M4 6h16a2 2 0 0 1 2 2v8a2 2 0 0 1-2 2H4a2 2 0 0 1-2-2V8a2 2 0 0 1 2-2Z",
      "m22 8-10 6L2 8",
    ],
    bloom: [
      "M12 3v18",
      "M4.2 7.5l15.6 9",
      "M19.8 7.5l-15.6 9",
    ],
    forum: [
      "M21 11.5a8.38 8.38 0 0 1-.9 3.8 8.5 8.5 0 0 1-7.6 4.7 8.38 8.38 0 0 1-3.8-.9L3 21l1.9-5.7a8.38 8.38 0 0 1-.9-3.8 8.5 8.5 0 0 1 4.7-7.6 8.38 8.38 0 0 1 3.8-.9h.5a8.48 8.48 0 0 1 8 8v.5Z",
    ],
    music: [
      "M9 18V6l11-2v12",
      "M6 18a3 3 0 1 0 3-3 3 3 0 0 0-3 3Z",
      "M17 16a3 3 0 1 0 3-3 3 3 0 0 0-3 3Z",
    ],
    calendar: [
      "M4 7a2 2 0 0 1 2-2h12a2 2 0 0 1 2 2v11a2 2 0 0 1-2 2H6a2 2 0 0 1-2-2V7Z",
      "M16 3v4",
      "M8 3v4",
      "M4 11h16",
    ],
    doc: [
      "M14 3H7a2 2 0 0 0-2 2v14a2 2 0 0 0 2 2h10a2 2 0 0 0 2-2V8Z",
      "M14 3v5h5",
      "M9 13h6",
      "M9 17h4",
    ],
    code: [
      "m16 18 6-6-6-6",
      "m8 6-6 6 6 6",
    ],
    x: [
      "M4 4l16 16",
      "M20 4L4 20",
    ],
  };

  function iconKeyForUrl(urlStr) {
    try {
      const host = new URL(urlStr).hostname.toLowerCase();
      if (host.includes("github.com")) return "github";
      if (host.includes("music.youtube.com") || host.includes("spotify.com")) return "music";
      if (host.includes("youtube.com") || host.includes("youtu.be")) return "youtube";
      if (host.includes("mail.") || host.includes("gmail.com") || host.includes("proton.me")) return "mail";
      if (
        host.includes("claude.ai") ||
        host.includes("chatgpt.com") ||
        host.includes("perplexity.ai") ||
        host.includes("gemini.google.com")
      ) {
        return "bloom";
      }
      if (host.includes("reddit.com")) return "forum";
      if (host.includes("calendar.")) return "calendar";
      if (host.includes("docs.google.com") || host.includes("drive.google.com")) return "doc";
      if (host === "localhost" || host.includes("127.0.0.1")) return "code";
      if (host === "x.com" || host.endsWith(".x.com") || host.includes("twitter.com")) return "x";
    } catch {
      // fall through
    }
    return null;
  }

  function createIconNode(title, url) {
    const key = iconKeyForUrl(url);
    if (key && ICON_PATHS[key]) {
      const svg = document.createElementNS(SVG_NS, "svg");
      svg.setAttribute("viewBox", "0 0 24 24");
      svg.setAttribute("fill", "none");
      svg.setAttribute("stroke", "currentColor");
      svg.setAttribute("stroke-width", "1.45");
      svg.setAttribute("stroke-linecap", "round");
      svg.setAttribute("stroke-linejoin", "round");
      for (const d of ICON_PATHS[key]) {
        const path = document.createElementNS(SVG_NS, "path");
        path.setAttribute("d", d);
        svg.appendChild(path);
      }
      return svg;
    }

    const span = document.createElement("span");
    span.className = "pin-monogram";
    const firstChar = (title || "?").trim().charAt(0).toUpperCase() || "·";
    span.textContent = firstChar;
    return span;
  }

  function tintForIndex(idx) {
    return PALETTE_TINTS[idx % PALETTE_TINTS.length];
  }

  function shortPinLabel(title, urlStr) {
    let label = (title || "").trim();
    // Strip leading unread counts like "(12) Inbox"
    label = label.replace(/^\(\d[\d,]*\+?\)\s*/, "");
    // Trim common long site suffixes ("Page - Site Name" / "Page | Site Name")
    const splitMatch = label.split(/\s+[—–|-]\s+/);
    if (splitMatch.length > 1 && splitMatch[0].length >= 2) {
      label = splitMatch[0].trim();
    }
    if (!label || /^https?:\/\//i.test(label)) {
      try {
        const u = new URL(urlStr);
        if (u.hostname === "localhost") return `localhost:${u.port || "80"}`;
        const host = u.hostname.replace(/^www\./, "");
        return host.split(".")[0] || host;
      } catch {
        return label || "Pinned";
      }
    }
    return label;
  }

  // Safe localStorage helpers
  function readStorage(key, fallback) {
    try {
      const raw = window.localStorage.getItem(key);
      return raw === null ? fallback : raw;
    } catch {
      return fallback;
    }
  }

  function writeStorage(key, value) {
    try {
      window.localStorage.setItem(key, value);
    } catch {
      // ignore
    }
  }

  function normalizeUrl(input) {
    const raw = input.trim();
    if (!raw) return null;
    if (/^[a-zA-Z][a-zA-Z0-9+.-]*:\/\//.test(raw)) return raw;
    if (/^localhost(:\d+)?(\/.*)?$/i.test(raw)) return `http://${raw}`;
    if (/^\d{1,3}(\.\d{1,3}){3}(:\d+)?(\/.*)?$/.test(raw)) return `http://${raw}`;
    return `https://${raw}`;
  }

  function looksLikeUrl(text) {
    if (/^[a-zA-Z][a-zA-Z0-9+.-]*:\/\//.test(text)) return text;
    if (/^localhost(:\d+)?(\/.*)?$/i.test(text)) return `http://${text}`;
    if (/^\d{1,3}(\.\d{1,3}){3}(:\d+)?(\/.*)?$/.test(text)) return `http://${text}`;
    if (!/\s/.test(text) && /^[a-zA-Z0-9-]+(\.[a-zA-Z0-9-]+)+(\/.*)?$/.test(text)) {
      return `https://${text}`;
    }
    return null;
  }

  // =========================================================================
  // Clock & Date
  // =========================================================================

  function updateClock() {
    const now = new Date();
    const h = now.getHours();
    const m = now.getMinutes();

    document.getElementById("clock-hours").textContent = String(h).padStart(2, "0");
    document.getElementById("clock-minutes").textContent = String(m).padStart(2, "0");

    document.getElementById("date-display").textContent = now.toLocaleDateString("en-US", {
      weekday: "long",
      month: "long",
      day: "numeric",
    });
  }

  // =========================================================================
  // Search Capsule + Quiet Bang Support
  // =========================================================================

  let engineIndex = 0;
  const savedEngine = readStorage(STORAGE_KEYS.engine, "google");
  const engMatch = DEFAULT_ENGINES.findIndex((e) => e.id === savedEngine);
  if (engMatch >= 0) engineIndex = engMatch;

  const searchInput = document.getElementById("search-input");
  const bangBadge = document.getElementById("bang-badge");
  const engineToggle = document.getElementById("engine-toggle");

  function syncEngineUI() {
    engineToggle.textContent = DEFAULT_ENGINES[engineIndex].name;
  }

  engineToggle.addEventListener("click", () => {
    engineIndex = (engineIndex + 1) % DEFAULT_ENGINES.length;
    writeStorage(STORAGE_KEYS.engine, DEFAULT_ENGINES[engineIndex].id);
    syncEngineUI();
    searchInput.focus();
  });

  function parseBang(raw) {
    const trimmed = raw.trimStart();
    const match = trimmed.match(/^(!\S+)(?:\s+(.*))?$/);
    if (!match) return null;
    const bang = BANG_MAP.get(match[1].toLowerCase());
    if (!bang) return null;
    return {
      bang,
      hasSpace: /\s/.test(trimmed),
      query: (match[2] || "").trim(),
    };
  }

  searchInput.addEventListener("input", () => {
    const parsed = parseBang(searchInput.value);
    if (parsed && parsed.hasSpace) {
      bangBadge.textContent = parsed.bang.name;
      bangBadge.hidden = false;
    } else {
      bangBadge.hidden = true;
    }
  });

  document.getElementById("search-form").addEventListener("submit", (event) => {
    event.preventDefault();
    const raw = searchInput.value.trim();
    if (!raw) return;

    const parsed = parseBang(raw);
    if (parsed) {
      if (parsed.query) {
        window.location.assign(parsed.bang.url.replace("{q}", encodeURIComponent(parsed.query)));
      } else {
        window.location.assign(new URL(parsed.bang.url).origin);
      }
      return;
    }

    const direct = looksLikeUrl(raw);
    if (direct) {
      window.location.assign(direct);
      return;
    }

    const eng = DEFAULT_ENGINES[engineIndex];
    window.location.assign(eng.url.replace("{q}", encodeURIComponent(raw)));
  });

  // =========================================================================
  // Pinned Bar (Live Zen Pinned Tabs & Essentials via browser.tabs)
  // =========================================================================

  const hasBrowserTabs =
    typeof browser !== "undefined" &&
    browser.tabs &&
    typeof browser.tabs.query === "function";

  let editPins = false;
  let livePins = [];

  function loadLocalPins() {
    const raw = readStorage(STORAGE_KEYS.pins, null);
    if (raw) {
      try {
        const parsed = JSON.parse(raw);
        if (Array.isArray(parsed)) return parsed;
      } catch {
        // fall through
      }
    }
    const seed = window.OMARCHY_ZEN_SEED;
    if (seed && Array.isArray(seed.pins)) {
      return seed.pins;
    }
    return [];
  }

  function saveLocalPins(pins) {
    writeStorage(STORAGE_KEYS.pins, JSON.stringify(pins));
  }

  async function refreshPins() {
    if (hasBrowserTabs) {
      try {
        const tabs = await browser.tabs.query({ pinned: true, currentWindow: true });
        const selfUrl = window.location.href;
        livePins = tabs
          .filter((t) => {
            if (t.hidden) return false;
            const url = t.url || "";
            if (!url || url === "about:blank" || url === selfUrl) return false;
            return true;
          })
          .map((t) => ({
            tabId: t.id,
            windowId: t.windowId,
            title: shortPinLabel(t.title, t.url),
            fullTitle: t.title || t.url,
            url: t.url,
          }));
      } catch {
        livePins = loadLocalPins();
      }
    } else {
      livePins = loadLocalPins();
    }
    renderPins();
  }

  function renderPins() {
    const bar = document.getElementById("pinned-bar");
    const editBtn = document.getElementById("pin-edit-btn");
    editBtn.textContent = editPins ? "Done" : "Edit";
    editBtn.classList.toggle("is-active", editPins);

    bar.textContent = "";

    if (livePins.length === 0) {
      const empty = document.createElement("div");
      empty.className = "pin-empty";

      const msg = document.createElement("span");
      msg.textContent = "No pinned tabs in this workspace — pin any tab in Zen or add one here.";

      const cta = document.createElement("button");
      cta.type = "button";
      cta.className = "bm-empty-cta";
      cta.textContent = "+ Pin a site";
      cta.addEventListener("click", () => openModal("pin"));

      empty.append(msg, cta);
      bar.appendChild(empty);
      return;
    }

    livePins.forEach((pin, idx) => {
      const wrap = document.createElement("div");
      wrap.className = "pin-wrap";

      const a = document.createElement("a");
      a.className = "pin-tile";
      a.href = pin.url;
      a.title = pin.fullTitle ? `${pin.fullTitle}\n${pin.url}` : pin.url;
      a.style.setProperty("--pin-tint", tintForIndex(idx));

      // Clicking a live pinned tab focuses that tab directly instead of duplicating it
      if (hasBrowserTabs && typeof pin.tabId === "number") {
        a.addEventListener("click", async (e) => {
          if (e.ctrlKey || e.metaKey || e.shiftKey || e.button !== 0) return;
          e.preventDefault();
          try {
            await browser.tabs.update(pin.tabId, { active: true });
          } catch {
            window.location.assign(pin.url);
          }
        });
      }

      const iconBox = document.createElement("span");
      iconBox.className = "pin-icon";
      iconBox.appendChild(createIconNode(pin.title, pin.url));

      const label = document.createElement("span");
      label.className = "pin-label";
      label.textContent = pin.title;

      a.append(iconBox, label);
      wrap.appendChild(a);

      if (editPins) {
        const rm = document.createElement("button");
        rm.type = "button";
        rm.className = "pin-remove";
        rm.title = `Unpin ${pin.title}`;
        rm.textContent = "×";
        rm.addEventListener("click", async (e) => {
          e.preventDefault();
          e.stopPropagation();
          if (hasBrowserTabs && typeof pin.tabId === "number") {
            try {
              await browser.tabs.update(pin.tabId, { pinned: false });
              await refreshPins();
              return;
            } catch {
              // fall through
            }
          }
          const next = loadLocalPins().filter((_, i) => i !== idx);
          saveLocalPins(next);
          await refreshPins();
        });
        wrap.appendChild(rm);
      }

      bar.appendChild(wrap);
    });

    if (editPins) {
      const addWrap = document.createElement("div");
      addWrap.className = "pin-wrap";
      const addBtn = document.createElement("button");
      addBtn.type = "button";
      addBtn.className = "pin-tile pin-add-tile";
      addBtn.addEventListener("click", () => openModal("pin"));

      const iconBox = document.createElement("span");
      iconBox.className = "pin-icon";
      iconBox.textContent = "+";
      iconBox.style.fontSize = "24px";
      iconBox.style.fontWeight = "300";

      const label = document.createElement("span");
      label.className = "pin-label";
      label.textContent = "Pin site";

      addBtn.append(iconBox, label);
      addWrap.appendChild(addBtn);
      bar.appendChild(addWrap);
    }
  }

  document.getElementById("pin-edit-btn").addEventListener("click", () => {
    editPins = !editPins;
    renderPins();
  });

  document.getElementById("pin-add-btn").addEventListener("click", () => openModal("pin"));

  // Real-time sync whenever tabs are pinned, unpinned, closed, renamed, or workspace changes
  if (hasBrowserTabs) {
    let pinRefreshTimer = null;
    const schedulePinRefresh = () => {
      window.clearTimeout(pinRefreshTimer);
      pinRefreshTimer = window.setTimeout(refreshPins, 60);
    };

    if (browser.tabs.onUpdated) {
      browser.tabs.onUpdated.addListener((_tabId, changeInfo) => {
        if (
          changeInfo.pinned !== undefined ||
          changeInfo.hidden !== undefined ||
          changeInfo.title !== undefined ||
          changeInfo.url !== undefined ||
          changeInfo.status === "complete"
        ) {
          schedulePinRefresh();
        }
      });
    }
    for (const evt of ["onCreated", "onRemoved", "onMoved", "onAttached", "onDetached"]) {
      if (browser.tabs[evt] && browser.tabs[evt].addListener) {
        browser.tabs[evt].addListener(schedulePinRefresh);
      }
    }
  }

  // =========================================================================
  // Bookmarks Bar & Folders (Live browser.bookmarks + Fallback)
  // =========================================================================

  const hasBrowserBookmarks =
    typeof browser !== "undefined" &&
    browser.bookmarks &&
    typeof browser.bookmarks.getTree === "function";

  let editBookmarks = false;
  let activeFolderId = "toolbar";
  let bookmarkFolders = [];

  function isBoilerplateMozillaFolder(node) {
    return (node.title || "").trim() === "Mozilla Firefox";
  }

  function extractFoldersFromTree(tree) {
    const folders = [];
    const root = tree && tree[0];
    if (!root || !Array.isArray(root.children)) return folders;

    const toolbar = root.children.find((c) => c.id === "toolbar_____");
    const menu = root.children.find((c) => c.id === "menu________");
    const unfiled = root.children.find((c) => c.id === "unfiled_____");

    const collectItems = (node) =>
      (node && Array.isArray(node.children) ? node.children : [])
        .filter((c) => c.url && !c.url.startsWith("place:"))
        .map((c) => ({ id: c.id, title: c.title || c.url, url: c.url }));

    folders.push({
      id: toolbar ? toolbar.id : "toolbar_____",
      title: "Bookmarks Bar",
      items: collectItems(toolbar),
    });

    const addSubfolders = (parent) => {
      if (!parent || !Array.isArray(parent.children)) return;
      for (const child of parent.children) {
        if (!child.url && Array.isArray(child.children)) {
          if (isBoilerplateMozillaFolder(child)) continue;
          const items = collectItems(child);
          if (items.length > 0) {
            folders.push({
              id: child.id,
              title: child.title || "Folder",
              items,
            });
          }
        }
      }
    };

    addSubfolders(toolbar);
    addSubfolders(menu);
    addSubfolders(unfiled);

    const otherItems = [...collectItems(menu), ...collectItems(unfiled)];
    if (otherItems.length > 0) {
      folders.push({
        id: menu ? menu.id : "menu________",
        title: "Saved",
        items: otherItems,
      });
    }

    return folders;
  }

  function loadLocalBookmarkFolders() {
    const raw = readStorage(STORAGE_KEYS.bookmarks, null);
    if (raw) {
      try {
        const parsed = JSON.parse(raw);
        if (Array.isArray(parsed) && parsed.length > 0) return parsed;
      } catch {
        // fall through
      }
    }
    const seed = window.OMARCHY_ZEN_SEED;
    if (seed && Array.isArray(seed.folders) && seed.folders.length > 0) {
      return seed.folders;
    }
    return [{ id: "toolbar", title: "Bookmarks Bar", items: [] }];
  }

  function saveLocalBookmarkFolders(folders) {
    writeStorage(STORAGE_KEYS.bookmarks, JSON.stringify(folders));
  }

  async function refreshBookmarks() {
    if (hasBrowserBookmarks) {
      try {
        const tree = await browser.bookmarks.getTree();
        bookmarkFolders = extractFoldersFromTree(tree);
      } catch {
        bookmarkFolders = loadLocalBookmarkFolders();
      }
    } else {
      bookmarkFolders = loadLocalBookmarkFolders();
    }

    if (!bookmarkFolders.some((f) => f.id === activeFolderId)) {
      activeFolderId = bookmarkFolders[0] ? bookmarkFolders[0].id : "toolbar";
    }
    renderBookmarks();
  }

  function renderBookmarks() {
    const tabsEl = document.getElementById("bookmark-tabs");
    const listEl = document.getElementById("bookmarks-list");
    const editBtn = document.getElementById("bm-edit-btn");

    editBtn.textContent = editBookmarks ? "Done" : "Edit";
    editBtn.classList.toggle("is-active", editBookmarks);

    tabsEl.textContent = "";
    for (const folder of bookmarkFolders) {
      const tab = document.createElement("button");
      tab.type = "button";
      tab.role = "tab";
      tab.className = "bm-tab" + (folder.id === activeFolderId ? " is-active" : "");
      tab.textContent = folder.title;
      tab.setAttribute("aria-selected", String(folder.id === activeFolderId));
      tab.addEventListener("click", () => {
        activeFolderId = folder.id;
        renderBookmarks();
      });
      tabsEl.appendChild(tab);
    }

    const active = bookmarkFolders.find((f) => f.id === activeFolderId) || bookmarkFolders[0];
    const items = active ? active.items : [];
    listEl.textContent = "";

    if (!items || items.length === 0) {
      const empty = document.createElement("div");
      empty.className = "bm-empty";

      const msg = document.createElement("span");
      msg.textContent =
        "No bookmarks here yet — bookmark any page in Zen or add one directly.";

      const cta = document.createElement("button");
      cta.type = "button";
      cta.className = "bm-empty-cta";
      cta.textContent = "+ Add bookmark";
      cta.addEventListener("click", () => openModal("bookmark"));

      empty.append(msg, cta);
      listEl.appendChild(empty);
      return;
    }

    items.forEach((item, idx) => {
      const wrap = document.createElement("div");
      wrap.className = "bm-pill-wrap";

      const a = document.createElement("a");
      a.className = "bm-pill";
      a.href = item.url;
      a.title = item.url;
      a.style.setProperty("--bm-tint", tintForIndex(idx));

      const dot = document.createElement("span");
      dot.className = "bm-dot";
      dot.setAttribute("aria-hidden", "true");

      const text = document.createElement("span");
      text.className = "bm-title";
      text.textContent = item.title;

      a.append(dot, text);
      wrap.appendChild(a);

      if (editBookmarks) {
        const rm = document.createElement("button");
        rm.type = "button";
        rm.className = "bm-remove";
        rm.title = `Remove ${item.title}`;
        rm.textContent = "×";
        rm.addEventListener("click", async (e) => {
          e.preventDefault();
          if (hasBrowserBookmarks && item.id) {
            try {
              await browser.bookmarks.remove(item.id);
              await refreshBookmarks();
              return;
            } catch {
              // fall through to local
            }
          }
          const folders = loadLocalBookmarkFolders();
          const target = folders.find((f) => f.id === activeFolderId) || folders[0];
          if (target) {
            target.items = target.items.filter((_, i) => i !== idx);
            saveLocalBookmarkFolders(folders);
            await refreshBookmarks();
          }
        });
        wrap.appendChild(rm);
      }

      listEl.appendChild(wrap);
    });
  }

  document.getElementById("bm-edit-btn").addEventListener("click", () => {
    editBookmarks = !editBookmarks;
    renderBookmarks();
  });

  document.getElementById("bm-add-btn").addEventListener("click", () => openModal("bookmark"));

  if (hasBrowserBookmarks) {
    for (const evt of ["onCreated", "onRemoved", "onChanged", "onMoved"]) {
      if (browser.bookmarks[evt] && browser.bookmarks[evt].addListener) {
        browser.bookmarks[evt].addListener(() => {
          refreshBookmarks();
        });
      }
    }
  }

  // =========================================================================
  // Clean Add Pin / Bookmark Modal
  // =========================================================================

  const modal = document.getElementById("item-modal");
  const modalTitle = document.getElementById("modal-title");
  const itemForm = document.getElementById("item-form");
  const itemTitleInput = document.getElementById("item-title");
  const itemUrlInput = document.getElementById("item-url");
  const itemError = document.getElementById("item-error");
  let modalMode = "pin";

  function openModal(mode) {
    modalMode = mode;
    modalTitle.textContent = mode === "pin" ? "Pin a Site" : "Add Bookmark";
    itemTitleInput.value = "";
    itemUrlInput.value = "";
    itemTitleInput.required = mode !== "pin";
    itemTitleInput.placeholder =
      mode === "pin" ? "Optional (auto-filled from page)" : "e.g. GitHub";
    itemError.hidden = true;
    modal.hidden = false;
    (mode === "pin" ? itemUrlInput : itemTitleInput).focus();
  }

  function closeModal() {
    modal.hidden = true;
  }

  document.getElementById("modal-close").addEventListener("click", closeModal);
  document.getElementById("modal-cancel").addEventListener("click", closeModal);
  modal.addEventListener("click", (e) => {
    if (e.target === modal) closeModal();
  });

  itemForm.addEventListener("submit", async (e) => {
    e.preventDefault();
    const rawTitle = itemTitleInput.value.trim();
    const url = normalizeUrl(itemUrlInput.value);

    if (!url || (modalMode === "bookmark" && !rawTitle)) {
      itemError.textContent =
        modalMode === "pin"
          ? "Please enter an address to pin."
          : "Please enter both a name and an address.";
      itemError.hidden = false;
      return;
    }

    try {
      new URL(url);
    } catch {
      itemError.textContent = "That doesn't look like a valid address.";
      itemError.hidden = false;
      return;
    }

    if (modalMode === "pin") {
      if (hasBrowserTabs) {
        try {
          await browser.tabs.create({ url, pinned: true, active: false });
          await refreshPins();
          closeModal();
          return;
        } catch {
          // fall through to local storage
        }
      }
      const pins = loadLocalPins();
      pins.push({ title: rawTitle || shortPinLabel("", url), url });
      saveLocalPins(pins);
      await refreshPins();
      closeModal();
      return;
    }

    if (hasBrowserBookmarks) {
      try {
        await browser.bookmarks.create({
          parentId: activeFolderId || "toolbar_____",
          title: rawTitle,
          url,
        });
        await refreshBookmarks();
        closeModal();
        return;
      } catch {
        // fall through to local storage
      }
    }

    const folders = loadLocalBookmarkFolders();
    const target = folders.find((f) => f.id === activeFolderId) || folders[0];
    target.items.push({ title: rawTitle, url });
    saveLocalBookmarkFolders(folders);
    await refreshBookmarks();
    closeModal();
  });

  // Global keyboard shortcuts & visibility refresh
  document.addEventListener("keydown", (event) => {
    if (event.key === "Escape") {
      if (!modal.hidden) {
        closeModal();
        return;
      }
      if (editPins || editBookmarks) {
        editPins = false;
        editBookmarks = false;
        renderPins();
        renderBookmarks();
      }
      return;
    }

    const active = document.activeElement;
    const typing =
      active &&
      (active.tagName === "INPUT" ||
        active.tagName === "TEXTAREA" ||
        active.isContentEditable);

    if (!typing && event.key === "/") {
      event.preventDefault();
      searchInput.focus();
      searchInput.select();
    }
  });

  document.addEventListener("visibilitychange", () => {
    if (!document.hidden) {
      refreshPins();
      refreshBookmarks();
    }
  });

  // Init
  updateClock();
  window.setInterval(updateClock, 15000);
  syncEngineUI();
  refreshPins();
  refreshBookmarks();
})();
