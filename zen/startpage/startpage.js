(() => {
  "use strict";

  const STORAGE_KEYS = {
    links: "omarchy_zen_startpage_links_v1",
    engine: "omarchy_zen_startpage_engine_v1",
    notes: "omarchy_zen_startpage_notes_v1",
  };

  const DEFAULT_ENGINES = [
    { id: "google", name: "Google", url: "https://www.google.com/search?q={q}" },
    { id: "ddg", name: "DuckDuckGo", url: "https://duckduckgo.com/?q={q}" },
    { id: "perplexity", name: "Perplexity", url: "https://www.perplexity.ai/search?q={q}" },
  ];

  // Mirrors zen/search-bangs.json so bangs work identically in both the URL bar and startpage
  const BANGS = [
    { key: "!g", name: "Google", url: "https://www.google.com/search?q={q}" },
    { key: "!ddg", name: "DuckDuckGo", url: "https://duckduckgo.com/?q={q}" },
    { key: "!w", name: "Wikipedia", url: "https://en.wikipedia.org/w/index.php?search={q}", quick: true },
    { key: "!p", name: "Perplexity", url: "https://www.perplexity.ai/search?q={q}" },
    { key: "!b", name: "Bing", url: "https://www.bing.com/search?q={q}" },
    { key: "!yt", name: "YouTube", url: "https://www.youtube.com/results?search_query={q}", quick: true },
    { key: "!ytm", name: "YouTube Music", url: "https://music.youtube.com/search?q={q}" },
    { key: "!gh", name: "GitHub", url: "https://github.com/search?q={q}&type=repositories", quick: true },
    { key: "!ghcode", name: "GitHub Code", url: "https://github.com/search?q={q}&type=code" },
    { key: "!r", name: "Reddit", url: "https://www.reddit.com/search/?q={q}", quick: true },
    { key: "!aw", name: "Arch Wiki", url: "https://wiki.archlinux.org/index.php?search={q}", quick: true },
    { key: "!aur", name: "AUR", url: "https://aur.archlinux.org/packages?K={q}" },
    { key: "!arch", name: "Arch Packages", url: "https://archlinux.org/packages/?q={q}" },
    { key: "!so", name: "Stack Overflow", url: "https://stackoverflow.com/search?q={q}", quick: true },
    { key: "!mdn", name: "MDN Docs", url: "https://developer.mozilla.org/en-US/search?q={q}" },
    { key: "!npm", name: "npm", url: "https://www.npmjs.com/search?q={q}" },
    { key: "!pypi", name: "PyPI", url: "https://pypi.org/search/?q={q}" },
    { key: "!crates", name: "crates.io", url: "https://crates.io/search?q={q}" },
    { key: "!maps", name: "Google Maps", url: "https://www.google.com/maps/search/{q}" },
    { key: "!gi", name: "Google Images", url: "https://www.google.com/search?tbm=isch&q={q}" },
    { key: "!tr", name: "Translate", url: "https://translate.google.com/?sl=auto&tl=en&text={q}&op=translate" },
    { key: "!scholar", name: "Scholar", url: "https://scholar.google.com/scholar?q={q}" },
    { key: "!amz", name: "Amazon", url: "https://www.amazon.com/s?k={q}" },
    { key: "!x", name: "X", url: "https://x.com/search?q={q}" },
    { key: "!gpt", name: "ChatGPT", url: "https://chatgpt.com/?q={q}", quick: true },
    { key: "!claude", name: "Claude", url: "https://claude.ai/new?q={q}", quick: true },
    { key: "!imdb", name: "IMDb", url: "https://www.imdb.com/find/?q={q}" },
  ];

  const BANG_MAP = new Map(BANGS.map((b) => [b.key.toLowerCase(), b]));

  const DEFAULT_GROUPS = [
    {
      title: "Dev",
      color: "var(--om-accent)",
      links: [
        { label: "GitHub", url: "https://github.com" },
        { label: "Localhost :3000", url: "http://localhost:3000" },
        { label: "Arch Wiki", url: "https://wiki.archlinux.org" },
        { label: "MDN Docs", url: "https://developer.mozilla.org" },
        { label: "Stack Overflow", url: "https://stackoverflow.com" },
      ],
    },
    {
      title: "AI",
      color: "var(--om-magenta)",
      links: [
        { label: "Claude", url: "https://claude.ai" },
        { label: "ChatGPT", url: "https://chatgpt.com" },
        { label: "Perplexity", url: "https://www.perplexity.ai" },
        { label: "Hugging Face", url: "https://huggingface.co" },
        { label: "Kaggle", url: "https://www.kaggle.com" },
      ],
    },
    {
      title: "Media",
      color: "var(--om-yellow)",
      links: [
        { label: "YouTube", url: "https://www.youtube.com" },
        { label: "YT Music", url: "https://music.youtube.com" },
        { label: "Reddit", url: "https://www.reddit.com" },
        { label: "X", url: "https://x.com" },
        { label: "Hacker News", url: "https://news.ycombinator.com" },
      ],
    },
    {
      title: "Daily",
      color: "var(--om-green)",
      links: [
        { label: "Gmail", url: "https://mail.google.com" },
        { label: "Calendar", url: "https://calendar.google.com" },
        { label: "Drive", url: "https://drive.google.com" },
        { label: "Scholar", url: "https://scholar.google.com" },
        { label: "Maps", url: "https://maps.google.com" },
      ],
    },
  ];

  const ZEN_SHORTCUTS = [
    ["Alt + 1..8", "Switch to tab 1–8"],
    ["Alt + 9", "Switch to last tab"],
    ["Ctrl + 1..9", "Switch to workspace 1–9"],
    ["Ctrl + Alt + ←/→", "Previous / next workspace"],
    ["Ctrl + Alt + W", "Create new workspace"],
    ["Ctrl + S", "Toggle compact mode"],
    ["Alt + B", "Toggle sidebar"],
    ["Ctrl + Alt + V / H", "Split view vertical / horizontal"],
    ["Ctrl + Alt + G / U", "Split view grid / unsplit"],
    ["Ctrl + Shift + D", "Pin / unpin tab"],
    ["Ctrl + Alt + D", "Duplicate tab"],
    ["Ctrl + Shift + C", "Copy current URL"],
    ["Ctrl + Shift + A", "Search open tabs"],
    ["Ctrl + Alt + L", "Toggle Zen Library"],
    ["Alt + Home", "Open this startpage"],
  ];

  // Safe localStorage wrapper (never throws in restricted contexts)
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

  // Clock & Greeting
  function updateClock() {
    const now = new Date();
    const h = now.getHours();
    const m = now.getMinutes();

    document.getElementById("clock-hours").textContent = String(h).padStart(2, "0");
    document.getElementById("clock-minutes").textContent = String(m).padStart(2, "0");

    const dateStr = now.toLocaleDateString("en-US", {
      weekday: "long",
      month: "short",
      day: "2-digit",
    });
    document.getElementById("date-display").textContent = dateStr;

    let greeting = "Good evening";
    if (h >= 5 && h < 12) greeting = "Good morning";
    else if (h >= 12 && h < 17) greeting = "Good afternoon";
    else if (h >= 22 || h < 5) greeting = "Late session";
    document.getElementById("greeting-display").textContent = greeting;
  }

  // Default Engine State
  let engineIndex = 0;
  const savedEngine = readStorage(STORAGE_KEYS.engine, "google");
  const foundIdx = DEFAULT_ENGINES.findIndex((e) => e.id === savedEngine);
  if (foundIdx >= 0) engineIndex = foundIdx;

  const engineToggleBtn = document.getElementById("engine-toggle");
  const searchInput = document.getElementById("search-input");
  const bangBadge = document.getElementById("bang-badge");

  function syncEngineUI() {
    const eng = DEFAULT_ENGINES[engineIndex];
    engineToggleBtn.textContent = eng.name;
    searchInput.placeholder = `Search ${eng.name}, enter a URL, or use a bang (!yt, !gh, !aw, !gpt)…`;
  }

  engineToggleBtn.addEventListener("click", () => {
    engineIndex = (engineIndex + 1) % DEFAULT_ENGINES.length;
    writeStorage(STORAGE_KEYS.engine, DEFAULT_ENGINES[engineIndex].id);
    syncEngineUI();
    searchInput.focus();
  });

  // Bang Parsing & Search Submission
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

  function looksLikeUrl(text) {
    if (/^[a-zA-Z][a-zA-Z0-9+.-]*:\/\//.test(text)) return text;
    if (/^localhost(:\d+)?(\/.*)?$/i.test(text)) return `http://${text}`;
    if (/^\d{1,3}(\.\d{1,3}){3}(:\d+)?(\/.*)?$/.test(text)) return `http://${text}`;
    if (!/\s/.test(text) && /^[a-zA-Z0-9-]+(\.[a-zA-Z0-9-]+)+(\/.*)?$/.test(text)) {
      return `https://${text}`;
    }
    return null;
  }

  function updateBangBadge() {
    const parsed = parseBang(searchInput.value);
    if (parsed && parsed.hasSpace) {
      bangBadge.textContent = parsed.bang.name;
      bangBadge.hidden = false;
    } else {
      bangBadge.hidden = true;
    }
  }

  searchInput.addEventListener("input", updateBangBadge);

  document.getElementById("search-form").addEventListener("submit", (event) => {
    event.preventDefault();
    const raw = searchInput.value.trim();
    if (!raw) return;

    const parsed = parseBang(raw);
    if (parsed) {
      if (parsed.query) {
        const target = parsed.bang.url.replace("{q}", encodeURIComponent(parsed.query));
        window.location.assign(target);
      } else {
        // Bare bang (e.g. "!yt") opens the site's origin
        window.location.assign(new URL(parsed.bang.url).origin);
      }
      return;
    }

    const directUrl = looksLikeUrl(raw);
    if (directUrl) {
      window.location.assign(directUrl);
      return;
    }

    const eng = DEFAULT_ENGINES[engineIndex];
    window.location.assign(eng.url.replace("{q}", encodeURIComponent(raw)));
  });

  // Render Quick Bang Chips
  function renderBangStrip() {
    const strip = document.getElementById("bang-strip");
    strip.textContent = "";
    for (const bang of BANGS.filter((b) => b.quick)) {
      const btn = document.createElement("button");
      btn.type = "button";
      btn.className = "bang-chip";
      btn.title = `Search ${bang.name} with ${bang.key}`;

      const keySpan = document.createElement("span");
      keySpan.className = "bang-key";
      keySpan.textContent = bang.key;

      const nameSpan = document.createElement("span");
      nameSpan.textContent = bang.name;

      btn.append(keySpan, nameSpan);
      btn.addEventListener("click", () => {
        const current = searchInput.value.trim();
        const existing = parseBang(current);
        const remainder = existing ? existing.query : current;
        searchInput.value = `${bang.key} ${remainder}`;
        updateBangBadge();
        searchInput.focus();
      });
      strip.appendChild(btn);
    }
  }

  // Links Grid (with local customization)
  function loadGroups() {
    const raw = readStorage(STORAGE_KEYS.links, null);
    if (!raw) return DEFAULT_GROUPS;
    try {
      const parsed = JSON.parse(raw);
      if (Array.isArray(parsed) && parsed.length > 0) return parsed;
    } catch {
      // fall through
    }
    return DEFAULT_GROUPS;
  }

  function shortHost(urlStr) {
    try {
      const u = new URL(urlStr);
      if (u.hostname === "localhost") return `:${u.port || "80"}`;
      return u.hostname.replace(/^www\./, "");
    } catch {
      return "";
    }
  }

  function renderLinks() {
    const grid = document.getElementById("links-grid");
    const groups = loadGroups();
    grid.textContent = "";

    groups.forEach((group, idx) => {
      const card = document.createElement("article");
      card.className = "link-group";
      if (group.color) {
        card.style.setProperty("--group-accent", group.color);
      }

      const header = document.createElement("div");
      header.className = "group-header";

      const title = document.createElement("span");
      title.className = "group-title";
      title.textContent = group.title || `Group ${idx + 1}`;

      const index = document.createElement("span");
      index.className = "group-index";
      index.textContent = String(idx + 1).padStart(2, "0");

      header.append(title, index);

      const list = document.createElement("ul");
      list.className = "group-links";

      for (const item of group.links || []) {
        const li = document.createElement("li");
        const a = document.createElement("a");
        a.className = "link-item";
        a.href = item.url;

        const left = document.createElement("span");
        left.className = "link-left";

        const bullet = document.createElement("span");
        bullet.className = "link-bullet";
        bullet.setAttribute("aria-hidden", "true");

        const label = document.createElement("span");
        label.className = "link-label";
        label.textContent = item.label;

        left.append(bullet, label);

        const host = document.createElement("span");
        host.className = "link-host";
        host.textContent = shortHost(item.url);

        a.append(left, host);
        li.appendChild(a);
        list.appendChild(li);
      }

      card.append(header, list);
      grid.appendChild(card);
    });
  }

  // Reference Modal Content
  function renderReferenceLists() {
    const shortcutsList = document.getElementById("shortcuts-list");
    shortcutsList.textContent = "";
    for (const [keys, desc] of ZEN_SHORTCUTS) {
      const dt = document.createElement("dt");
      dt.textContent = keys;
      const dd = document.createElement("dd");
      dd.textContent = desc;
      shortcutsList.append(dt, dd);
    }

    const bangsList = document.getElementById("bangs-list");
    bangsList.textContent = "";
    for (const b of BANGS) {
      const dt = document.createElement("dt");
      dt.textContent = b.key;
      const dd = document.createElement("dd");
      dd.textContent = b.name;
      bangsList.append(dt, dd);
    }
  }

  // Scratchpad
  const scratchpadDrawer = document.getElementById("scratchpad-drawer");
  const scratchpadText = document.getElementById("scratchpad-text");
  const scratchpadStatus = document.getElementById("scratchpad-status");
  let saveTimer = null;

  scratchpadText.value = readStorage(STORAGE_KEYS.notes, "");

  scratchpadText.addEventListener("input", () => {
    scratchpadStatus.textContent = "saving…";
    window.clearTimeout(saveTimer);
    saveTimer = window.setTimeout(() => {
      writeStorage(STORAGE_KEYS.notes, scratchpadText.value);
      scratchpadStatus.textContent = "saved";
    }, 250);
  });

  document.getElementById("scratchpad-btn").addEventListener("click", () => {
    scratchpadDrawer.hidden = !scratchpadDrawer.hidden;
    if (!scratchpadDrawer.hidden) scratchpadText.focus();
  });

  // Modals (Shortcuts & Edit Links)
  const shortcutsModal = document.getElementById("shortcuts-modal");
  const editModal = document.getElementById("edit-modal");
  const editJson = document.getElementById("edit-json");
  const editError = document.getElementById("edit-error");

  document.getElementById("shortcuts-btn").addEventListener("click", () => {
    shortcutsModal.hidden = false;
  });

  document.getElementById("edit-btn").addEventListener("click", () => {
    editJson.value = JSON.stringify(loadGroups(), null, 2);
    editError.hidden = true;
    editModal.hidden = false;
    editJson.focus();
  });

  document.getElementById("edit-save").addEventListener("click", () => {
    try {
      const parsed = JSON.parse(editJson.value);
      if (!Array.isArray(parsed)) throw new Error("Root must be an array of groups.");
      for (const g of parsed) {
        if (!g || typeof g.title !== "string" || !Array.isArray(g.links)) {
          throw new Error("Each group needs a 'title' string and 'links' array.");
        }
      }
      writeStorage(STORAGE_KEYS.links, JSON.stringify(parsed));
      renderLinks();
      editModal.hidden = true;
    } catch (err) {
      editError.textContent = err.message;
      editError.hidden = false;
    }
  });

  document.getElementById("edit-reset").addEventListener("click", () => {
    try {
      window.localStorage.removeItem(STORAGE_KEYS.links);
    } catch {
      // ignore
    }
    editJson.value = JSON.stringify(DEFAULT_GROUPS, null, 2);
    editError.hidden = true;
    renderLinks();
  });

  // Close buttons & backdrop clicks
  document.querySelectorAll("[data-close]").forEach((btn) => {
    btn.addEventListener("click", () => {
      const target = document.getElementById(btn.getAttribute("data-close"));
      if (target) target.hidden = true;
    });
  });

  [shortcutsModal, editModal].forEach((modal) => {
    modal.addEventListener("click", (event) => {
      if (event.target === modal) modal.hidden = true;
    });
  });

  // Global keyboard shortcuts
  document.addEventListener("keydown", (event) => {
    if (event.key === "Escape") {
      shortcutsModal.hidden = true;
      editModal.hidden = true;
      scratchpadDrawer.hidden = true;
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

  // Init
  updateClock();
  window.setInterval(updateClock, 15000);
  syncEngineUI();
  renderBangStrip();
  renderLinks();
  renderReferenceLists();
})();
