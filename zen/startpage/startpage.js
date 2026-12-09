(() => {
  "use strict";

  const STORAGE_KEYS = {
    pins: "omarchy_zen_pins_v3",
    bookmarks: "omarchy_zen_bookmarks_v2",
    engine: "omarchy_zen_engine_v2",
    weather: "omarchy_zen_weather_v1",
    geo: "omarchy_zen_geo_v1",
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

  // Minimal monochrome SVG marks (100% offline fallback when favIconUrl is absent)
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

  function createFallbackIconNode(title, url) {
    const key = iconKeyForUrl(url);
    if (key && ICON_PATHS[key]) {
      const svg = document.createElementNS(SVG_NS, "svg");
      svg.setAttribute("viewBox", "0 0 24 24");
      svg.setAttribute("fill", "none");
      svg.setAttribute("stroke", "currentColor");
      svg.setAttribute("stroke-width", "1.65");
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

  function isRenderableFavicon(favIconUrl) {
    return (
      typeof favIconUrl === "string" &&
      (favIconUrl.startsWith("data:image/") || /^https?:\/\//i.test(favIconUrl))
    );
  }

  function appendPinIcon(container, pin) {
    const fallback = createFallbackIconNode(pin.title, pin.url);
    if (!isRenderableFavicon(pin.favIconUrl)) {
      container.appendChild(fallback);
      return;
    }

    const img = document.createElement("img");
    img.className = "pin-favicon";
    img.alt = "";
    img.decoding = "async";
    img.referrerPolicy = "no-referrer";
    img.addEventListener("error", () => {
      if (img.parentNode === container) {
        container.replaceChildren(fallback);
      }
    });
    img.src = pin.favIconUrl;
    container.appendChild(img);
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
      month: "short",
      day: "numeric",
    });
  }

  // =========================================================================
  // Current Weather (°C via Open-Meteo + GeoJS, wttr.in fallback)
  // =========================================================================

  const WEATHER_TTL_MS = 20 * 60 * 1000;
  const WEATHER_STALE_MAX_MS = 6 * 60 * 60 * 1000;
  const GEO_TTL_MS = 6 * 60 * 60 * 1000;

  const WEATHER_ICON_PATHS = {
    sun: [
      "M12 16a4 4 0 1 0 0-8 4 4 0 0 0 0 8Z",
      "M12 2v2",
      "M12 20v2",
      "m4.93 4.93 1.41 1.41",
      "m17.66 17.66 1.41 1.41",
      "M2 12h2",
      "M20 12h2",
      "m6.34 17.66-1.41 1.41",
      "m19.07 4.93-1.41 1.41",
    ],
    moon: [
      "M12 3a6 6 0 0 0 9 9 9 9 0 1 1-9-9Z",
    ],
    partly: [
      "M12 2v2",
      "m4.93 4.93 1.41 1.41",
      "M20 12h2",
      "m19.07 4.93-1.41 1.41",
      "M15.947 12.65a4 4 0 0 0-5.925-4.128",
      "M13 22H7a5 5 0 1 1 4.9-6H13a3 3 0 0 1 0 6Z",
    ],
    cloud: [
      "M17.5 19H9a7 7 0 1 1 6.71-9h1.79a4.5 4.5 0 1 1 0 9Z",
    ],
    fog: [
      "M4 14.899A7 7 0 1 1 15.71 8h1.79a4.5 4.5 0 0 1 2.5 8.242",
      "M16 17H7",
      "M17 21H9",
    ],
    rain: [
      "M4 14.899A7 7 0 1 1 15.71 8h1.79a4.5 4.5 0 0 1 2.5 8.242",
      "M16 14v6",
      "M8 14v6",
      "M12 16v6",
    ],
    snow: [
      "M4 14.899A7 7 0 1 1 15.71 8h1.79a4.5 4.5 0 0 1 2.5 8.242",
      "M8 15h.01",
      "M8 19h.01",
      "M12 17h.01",
      "M12 21h.01",
      "M16 15h.01",
      "M16 19h.01",
    ],
    storm: [
      "M6 16.326A7 7 0 1 1 15.71 8h1.79a4.5 4.5 0 0 1 .5 8.973",
      "m13 12-3 5h4l-3 5",
    ],
  };

  function mapWmoWeather(code, isDay) {
    if (code === 0) return { icon: isDay ? "sun" : "moon", desc: "Clear" };
    if (code === 1 || code === 2) return { icon: isDay ? "partly" : "cloud", desc: "Partly cloudy" };
    if (code === 3) return { icon: "cloud", desc: "Overcast" };
    if (code === 45 || code === 48) return { icon: "fog", desc: "Fog" };
    if (code >= 51 && code <= 57) return { icon: "rain", desc: "Drizzle" };
    if ((code >= 61 && code <= 67) || (code >= 80 && code <= 82)) return { icon: "rain", desc: "Rain" };
    if ((code >= 71 && code <= 77) || code === 85 || code === 86) return { icon: "snow", desc: "Snow" };
    if (code >= 95) return { icon: "storm", desc: "Thunderstorm" };
    return { icon: "cloud", desc: "Cloudy" };
  }

  function mapWwoWeather(codeNum, rawDesc) {
    const desc = (rawDesc || "").trim() || "Weather";
    if (codeNum === 113) return { icon: "sun", desc };
    if (codeNum === 116) return { icon: "partly", desc };
    if (codeNum === 119 || codeNum === 122) return { icon: "cloud", desc };
    if (codeNum === 143 || codeNum === 248 || codeNum === 260) return { icon: "fog", desc };
    if (codeNum >= 386) return { icon: "storm", desc };
    if (
      (codeNum >= 227 && codeNum <= 230) ||
      (codeNum >= 323 && codeNum <= 338) ||
      (codeNum >= 368 && codeNum <= 377)
    ) {
      return { icon: "snow", desc };
    }
    if (codeNum >= 176) return { icon: "rain", desc };
    return { icon: "cloud", desc };
  }

  function createWeatherSvg(iconKey) {
    const paths = WEATHER_ICON_PATHS[iconKey] || WEATHER_ICON_PATHS.cloud;
    const svg = document.createElementNS(SVG_NS, "svg");
    svg.setAttribute("viewBox", "0 0 24 24");
    svg.setAttribute("fill", "none");
    svg.setAttribute("stroke", "currentColor");
    svg.setAttribute("stroke-width", "1.85");
    svg.setAttribute("stroke-linecap", "round");
    svg.setAttribute("stroke-linejoin", "round");
    for (const d of paths) {
      const path = document.createElementNS(SVG_NS, "path");
      path.setAttribute("d", d);
      svg.appendChild(path);
    }
    return svg;
  }

  function renderWeather(data) {
    const chip = document.getElementById("weather-chip");
    const sep = document.getElementById("meta-sep");
    const iconEl = document.getElementById("weather-icon");
    const tempEl = document.getElementById("weather-temp");
    const descEl = document.getElementById("weather-desc");
    if (!chip || !sep || !iconEl || !tempEl || !descEl) return;

    if (!data || typeof data.tempC !== "number" || Number.isNaN(data.tempC)) {
      chip.hidden = true;
      sep.hidden = true;
      return;
    }

    const rounded = Math.round(data.tempC);
    iconEl.replaceChildren(createWeatherSvg(data.icon));
    tempEl.textContent = `${rounded}°C`;
    descEl.textContent = data.desc || "";
    chip.title = `${data.city ? `${data.city} · ` : ""}${rounded}°C (${data.desc || "Current"}) — Click to refresh`;
    sep.hidden = false;
    chip.hidden = false;
  }

  async function fetchJsonWithTimeout(url, timeoutMs = 4500) {
    const controller = new AbortController();
    const timer = window.setTimeout(() => controller.abort(), timeoutMs);
    try {
      const res = await fetch(url, { signal: controller.signal, cache: "no-store" });
      if (!res.ok) throw new Error(`HTTP ${res.status}`);
      return await res.json();
    } finally {
      window.clearTimeout(timer);
    }
  }

  async function getGeoLocation(force) {
    if (!force) {
      try {
        const cached = JSON.parse(readStorage(STORAGE_KEYS.geo, "null"));
        if (
          cached &&
          typeof cached.lat === "number" &&
          typeof cached.lon === "number" &&
          Date.now() - (cached.fetchedAt || 0) < GEO_TTL_MS
        ) {
          return cached;
        }
      } catch {
        // ignore
      }
    }

    const geo = await fetchJsonWithTimeout("https://get.geojs.io/v1/ip/geo.json", 4000);
    const lat = Number(geo && geo.latitude);
    const lon = Number(geo && geo.longitude);
    if (!Number.isFinite(lat) || !Number.isFinite(lon)) {
      throw new Error("Invalid geo coordinates");
    }
    const payload = {
      lat,
      lon,
      city: (geo && geo.city) || "",
      fetchedAt: Date.now(),
    };
    writeStorage(STORAGE_KEYS.geo, JSON.stringify(payload));
    return payload;
  }

  async function fetchLiveWeather(force) {
    try {
      const geo = await getGeoLocation(force);
      const url =
        `https://api.open-meteo.com/v1/forecast` +
        `?latitude=${encodeURIComponent(geo.lat)}` +
        `&longitude=${encodeURIComponent(geo.lon)}` +
        `&current=temperature_2m,weather_code,is_day&timezone=auto`;
      const om = await fetchJsonWithTimeout(url, 4500);
      const cur = om && om.current;
      if (cur && typeof cur.temperature_2m === "number") {
        const mapped = mapWmoWeather(Number(cur.weather_code), cur.is_day !== 0);
        return {
          tempC: cur.temperature_2m,
          icon: mapped.icon,
          desc: mapped.desc,
          city: geo.city || "",
          fetchedAt: Date.now(),
        };
      }
    } catch {
      // fall back to wttr.in
    }

    const wttr = await fetchJsonWithTimeout("https://wttr.in/?format=j1", 5500);
    const cur = wttr && wttr.current_condition && wttr.current_condition[0];
    if (!cur || cur.temp_C === undefined) {
      throw new Error("Weather unavailable");
    }
    const area =
      wttr.nearest_area &&
      wttr.nearest_area[0] &&
      wttr.nearest_area[0].areaName &&
      wttr.nearest_area[0].areaName[0] &&
      wttr.nearest_area[0].areaName[0].value;
    const rawDesc =
      cur.weatherDesc && cur.weatherDesc[0] && cur.weatherDesc[0].value;
    const mapped = mapWwoWeather(Number(cur.weatherCode), rawDesc);
    return {
      tempC: Number(cur.temp_C),
      icon: mapped.icon,
      desc: mapped.desc,
      city: area || "",
      fetchedAt: Date.now(),
    };
  }

  let weatherInFlight = false;

  async function refreshWeather(force = false) {
    let cached = null;
    try {
      cached = JSON.parse(readStorage(STORAGE_KEYS.weather, "null"));
    } catch {
      cached = null;
    }

    if (cached && typeof cached.tempC === "number") {
      const age = Date.now() - (cached.fetchedAt || 0);
      if (age < WEATHER_STALE_MAX_MS) {
        renderWeather(cached);
      }
      if (!force && age < WEATHER_TTL_MS) {
        return;
      }
    }

    if (weatherInFlight) return;
    weatherInFlight = true;
    try {
      const fresh = await fetchLiveWeather(force);
      writeStorage(STORAGE_KEYS.weather, JSON.stringify(fresh));
      renderWeather(fresh);
    } catch {
      // keep cached display if within stale threshold
    } finally {
      weatherInFlight = false;
    }
  }

  const weatherChipEl = document.getElementById("weather-chip");
  if (weatherChipEl) {
    weatherChipEl.addEventListener("click", () => refreshWeather(true));
  }

  // =========================================================================
  // Search Capsule + Live URL Autocomplete & Quiet Bang Support
  // =========================================================================

  const hasBrowserHistory =
    typeof browser !== "undefined" &&
    browser.history &&
    typeof browser.history.search === "function";

  let engineIndex = 0;
  const savedEngine = readStorage(STORAGE_KEYS.engine, "google");
  const engMatch = DEFAULT_ENGINES.findIndex((e) => e.id === savedEngine);
  if (engMatch >= 0) engineIndex = engMatch;

  const searchWrap = document.querySelector(".search-wrap");
  const searchInput = document.getElementById("search-input");
  const bangBadge = document.getElementById("bang-badge");
  const engineToggle = document.getElementById("engine-toggle");
  const suggestionsEl = document.getElementById("search-suggestions");

  searchInput.setAttribute("aria-autocomplete", "both");
  searchInput.setAttribute("aria-controls", "search-suggestions");
  searchInput.setAttribute("aria-expanded", "false");

  const POPULAR_BANG_KEYS = ["!gh", "!yt", "!aw", "!r", "!mdn", "!gpt", "!claude"];
  const SUGGESTION_LIMIT = 7;

  let currentSuggestions = [];
  let selectedSuggestionIndex = -1;
  let lastTypedRaw = "";
  let suggestTimer = null;
  let suggestToken = 0;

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

  function syncBangBadge() {
    const parsed = parseBang(searchInput.value);
    if (parsed && parsed.hasSpace) {
      bangBadge.textContent = parsed.bang.name;
      bangBadge.hidden = false;
    } else {
      bangBadge.hidden = true;
    }
  }

  function isNavigableUrl(urlStr) {
    return typeof urlStr === "string" && /^https?:\/\//i.test(urlStr);
  }

  function parseUrlParts(urlStr) {
    try {
      const u = new URL(urlStr);
      if (u.protocol !== "http:" && u.protocol !== "https:") return null;
      const host = u.host.toLowerCase().replace(/^www\./, "");
      const pathnameClean = u.pathname === "/" ? "" : u.pathname.replace(/\/+$/, "");
      const hostPath = host + pathnameClean;
      const displayUrl = hostPath + (u.search || "");
      const dedupeKey = `${host}${pathnameClean.toLowerCase()}${u.search || ""}`;
      return {
        host,
        hostPath,
        hostPathLower: hostPath.toLowerCase(),
        displayUrl,
        dedupeKey,
        isRoot: pathnameClean === "" && !u.search,
      };
    } catch {
      return null;
    }
  }

  function stripSchemeAndWww(str) {
    const m = str.match(/^(https?:\/\/)?(www\.)?(.*)$/i);
    return {
      prefix: (m[1] || "") + (m[2] || ""),
      rest: m[3] || "",
      restLower: (m[3] || "").toLowerCase(),
    };
  }

  function matchesAllTokens(haystackLower, tokens) {
    for (const t of tokens) {
      if (!haystackLower.includes(t)) return false;
    }
    return true;
  }

  function scoreCandidate(parts, title, qClean, tokens, baseScore, extras) {
    const titleLower = (title || "").toLowerCase();
    const displayLower = parts.displayUrl.toLowerCase();
    let score = baseScore;

    if (qClean) {
      if (parts.host === qClean) {
        score += 1800;
      } else if (parts.host.startsWith(qClean)) {
        score += 1350;
      } else if (parts.hostPathLower.startsWith(qClean)) {
        score += 1300;
      } else if (parts.host.includes(qClean)) {
        score += 480;
      } else if (displayLower.includes(qClean)) {
        score += 320;
      }

      if (parts.isRoot && parts.host.startsWith(qClean)) {
        score += 240;
      }

      if (titleLower.startsWith(qClean)) {
        score += 520;
      } else if (titleLower.includes(qClean)) {
        score += 220;
      }
    }

    if (tokens.length > 1) {
      let hostHits = 0;
      for (const t of tokens) {
        if (parts.host.includes(t)) hostHits += 1;
      }
      score += hostHits * 140;
    }

    if (extras) {
      if (extras.typedCount) score += Math.min(extras.typedCount * 85, 1200);
      if (extras.visitCount) score += Math.min(extras.visitCount * 6, 420);
      if (extras.pinned) score += 140;
      if (extras.lastVisitTime) {
        const ageDays = Math.max(0, (Date.now() - extras.lastVisitTime) / 86400000);
        if (ageDays < 30) {
          score += Math.round(240 * (1 - ageDays / 30));
        }
      }
    }

    return score;
  }

  function findInlineCompletion(typed, candidates) {
    if (!typed || /\s/.test(typed) || typed.startsWith("!")) return null;
    const { restLower } = stripSchemeAndWww(typed);
    if (!restLower) return null;

    const hasSlash = restLower.includes("/");

    if (!hasSlash) {
      // Aggregate best score per matching host so typing "git" autofills "github.com"
      const hostScores = new Map();
      for (const item of candidates) {
        if (!item.parts) continue;
        const h = item.parts.host;
        if (h.startsWith(restLower) && h.length > restLower.length) {
          const prev = hostScores.get(h) || -Infinity;
          const bonus = item.parts.isRoot ? 150 : 0;
          const next = item.score + bonus;
          if (next > prev) hostScores.set(h, next);
        }
      }
      let bestHost = null;
      let bestScore = -Infinity;
      for (const [h, sc] of hostScores.entries()) {
        if (sc > bestScore) {
          bestScore = sc;
          bestHost = h;
        }
      }
      if (!bestHost) return null;
      return typed + bestHost.slice(restLower.length);
    }

    // User already typed a "/" — complete host + path
    let bestPath = null;
    let bestScore = -Infinity;
    for (const item of candidates) {
      if (!item.parts) continue;
      if (
        item.parts.hostPathLower.startsWith(restLower) &&
        item.parts.hostPath.length > restLower.length
      ) {
        if (item.score > bestScore) {
          bestScore = item.score;
          bestPath = item.parts.hostPath;
        }
      }
    }
    if (!bestPath) return null;
    return typed + bestPath.slice(restLower.length);
  }

  function buildBangSuggestions(trimmed) {
    const qLower = trimmed.toLowerCase();
    let list;
    if (qLower === "!") {
      list = POPULAR_BANG_KEYS.map((k) => BANG_MAP.get(k)).filter(Boolean);
    } else {
      const needle = qLower.slice(1);
      const prefixHits = [];
      const nameHits = [];
      for (const [key, name, url] of BANGS) {
        if (key.startsWith(qLower)) {
          prefixHits.push({ key, name, url });
        } else if (name.toLowerCase().includes(needle)) {
          nameHits.push({ key, name, url });
        }
      }
      list = [...prefixHits, ...nameHits].slice(0, SUGGESTION_LIMIT);
    }

    return list.map((b) => ({
      kind: "bang",
      badge: "Bang",
      tint: "var(--om-yellow)",
      title: b.name,
      displayUrl: b.key,
      fillText: `${b.key} `,
      bang: b,
    }));
  }

  async function gatherSuggestions(raw) {
    const trimmed = raw.trim();
    if (!trimmed) return { items: [], allCandidates: [] };

    const parsedBang = parseBang(trimmed);
    if (parsedBang && parsedBang.hasSpace) {
      return { items: [], allCandidates: [] };
    }

    if (trimmed.startsWith("!") && !/\s/.test(trimmed)) {
      return { items: buildBangSuggestions(trimmed), allCandidates: [] };
    }

    const { restLower } = stripSchemeAndWww(trimmed);
    const searchNeedle = restLower || trimmed.toLowerCase();
    const tokens = searchNeedle.split(/\s+/).filter(Boolean);
    const qClean = tokens.length === 1 ? tokens[0] : "";
    const selfUrl = window.location.href;

    const [tabsRes, bmRes, histRes] = await Promise.all([
      hasBrowserTabs
        ? browser.tabs.query({}).catch(() => [])
        : Promise.resolve([]),
      hasBrowserBookmarks && typeof browser.bookmarks.search === "function"
        ? browser.bookmarks.search(searchNeedle).catch(() => [])
        : Promise.resolve(null),
      hasBrowserHistory
        ? browser.history
            .search({ text: searchNeedle, maxResults: 35, startTime: 0 })
            .catch(() => null)
        : Promise.resolve(null),
    ]);

    const rawCandidates = [];

    // 1. Open tabs
    for (const t of tabsRes || []) {
      if (!t || !isNavigableUrl(t.url) || t.url === selfUrl) continue;
      const parts = parseUrlParts(t.url);
      if (!parts) continue;
      const title = (t.title || parts.displayUrl).trim();
      const hay = `${parts.displayUrl} ${title}`.toLowerCase();
      if (!matchesAllTokens(hay, tokens)) continue;
      rawCandidates.push({
        kind: "tab",
        priority: 3,
        badge: "Tab",
        tint: "var(--om-accent)",
        title,
        url: t.url,
        displayUrl: parts.displayUrl,
        tabId: t.id,
        windowId: t.windowId,
        parts,
        score: scoreCandidate(parts, title, qClean, tokens, 360, {
          pinned: Boolean(t.pinned),
        }),
      });
    }

    // 2. Live bookmarks (or loaded bookmarkFolders fallback)
    const bookmarkSource = Array.isArray(bmRes)
      ? bmRes
      : bookmarkFolders.flatMap((f) => f.items || []);
    for (const b of bookmarkSource) {
      if (!b || !isNavigableUrl(b.url)) continue;
      const parts = parseUrlParts(b.url);
      if (!parts) continue;
      const title = (b.title || parts.displayUrl).trim();
      const hay = `${parts.displayUrl} ${title}`.toLowerCase();
      if (!matchesAllTokens(hay, tokens)) continue;
      rawCandidates.push({
        kind: "bookmark",
        priority: 2,
        badge: "Bookmark",
        tint: "var(--om-green)",
        title,
        url: b.url,
        displayUrl: parts.displayUrl,
        parts,
        score: scoreCandidate(parts, title, qClean, tokens, 310, null),
      });
    }

    // Also include livePins in case tabs API is unavailable
    if (!hasBrowserTabs) {
      for (const pin of livePins) {
        if (!pin || !isNavigableUrl(pin.url)) continue;
        const parts = parseUrlParts(pin.url);
        if (!parts) continue;
        const title = (pin.fullTitle || pin.title || parts.displayUrl).trim();
        const hay = `${parts.displayUrl} ${title}`.toLowerCase();
        if (!matchesAllTokens(hay, tokens)) continue;
        rawCandidates.push({
          kind: "bookmark",
          priority: 2,
          badge: "Pinned",
          tint: "var(--om-accent)",
          title,
          url: pin.url,
          displayUrl: parts.displayUrl,
          parts,
          score: scoreCandidate(parts, title, qClean, tokens, 340, { pinned: true }),
        });
      }
    }

    // 3. Live history (with places.sqlite seed fallback until Zen restarts for history perm)
    const seedHistory =
      window.OMARCHY_ZEN_SEED && Array.isArray(window.OMARCHY_ZEN_SEED.history)
        ? window.OMARCHY_ZEN_SEED.history
        : [];
    const historySource = Array.isArray(histRes) ? histRes : seedHistory;
    for (const h of historySource) {
      if (!h || !isNavigableUrl(h.url)) continue;
      const parts = parseUrlParts(h.url);
      if (!parts) continue;
      const title = (h.title || parts.displayUrl).trim();
      const hay = `${parts.displayUrl} ${title}`.toLowerCase();
      if (!matchesAllTokens(hay, tokens)) continue;
      rawCandidates.push({
        kind: "history",
        priority: 1,
        badge: "History",
        tint: "var(--om-fg-muted)",
        title,
        url: h.url,
        displayUrl: parts.displayUrl,
        parts,
        score: scoreCandidate(parts, title, qClean, tokens, 120, {
          typedCount: h.typedCount || 0,
          visitCount: h.visitCount || 0,
          lastVisitTime: h.lastVisitTime || 0,
        }),
      });
    }

    // Deduplicate by normalized URL, preferring Tab > Bookmark > History while keeping max score
    const deduped = new Map();
    for (const item of rawCandidates) {
      const key = item.parts.dedupeKey;
      const existing = deduped.get(key);
      if (!existing) {
        deduped.set(key, item);
      } else {
        const mergedScore = Math.max(existing.score, item.score);
        if (item.priority > existing.priority) {
          item.score = mergedScore;
          deduped.set(key, item);
        } else {
          existing.score = mergedScore;
        }
      }
    }

    const sorted = Array.from(deduped.values()).sort((a, b) => b.score - a.score);
    return {
      items: sorted.slice(0, SUGGESTION_LIMIT),
      allCandidates: sorted,
    };
  }

  function hideSuggestions() {
    currentSuggestions = [];
    selectedSuggestionIndex = -1;
    suggestionsEl.hidden = true;
    suggestionsEl.textContent = "";
    searchInput.setAttribute("aria-expanded", "false");
  }

  function updateSelectionHighlight() {
    const rows = suggestionsEl.querySelectorAll(".suggestion-item");
    rows.forEach((row, idx) => {
      const active = idx === selectedSuggestionIndex;
      row.classList.toggle("is-selected", active);
      row.setAttribute("aria-selected", String(active));
    });
  }

  async function activateSuggestion(item) {
    if (!item) return;

    if (item.kind === "bang") {
      searchInput.value = item.fillText;
      lastTypedRaw = item.fillText;
      syncBangBadge();
      hideSuggestions();
      searchInput.focus();
      searchInput.setSelectionRange(searchInput.value.length, searchInput.value.length);
      return;
    }

    hideSuggestions();

    if (item.kind === "tab" && hasBrowserTabs && typeof item.tabId === "number") {
      try {
        await browser.tabs.update(item.tabId, { active: true });
        if (
          typeof item.windowId === "number" &&
          browser.windows &&
          typeof browser.windows.update === "function"
        ) {
          await browser.windows.update(item.windowId, { focused: true }).catch(() => {});
        }
        return;
      } catch {
        // Tab closed between query and click; fall back to opening URL
      }
    }

    if (item.url) {
      window.location.assign(item.url);
    }
  }

  function renderSuggestions(items) {
    currentSuggestions = items;
    selectedSuggestionIndex = -1;
    suggestionsEl.textContent = "";

    if (!items || items.length === 0) {
      suggestionsEl.hidden = true;
      searchInput.setAttribute("aria-expanded", "false");
      return;
    }

    items.forEach((item, idx) => {
      const btn = document.createElement("button");
      btn.type = "button";
      btn.className = "suggestion-item";
      btn.setAttribute("role", "option");
      btn.setAttribute("aria-selected", "false");

      const text = document.createElement("span");
      text.className = "suggestion-text";

      const titleEl = document.createElement("span");
      titleEl.className = "suggestion-title";
      titleEl.textContent = item.title || item.displayUrl;
      text.appendChild(titleEl);

      if (item.displayUrl && item.displayUrl !== item.title) {
        const urlEl = document.createElement("span");
        urlEl.className = "suggestion-url";
        urlEl.textContent = item.displayUrl;
        text.appendChild(urlEl);
      }

      const kindEl = document.createElement("span");
      kindEl.className = "suggestion-kind";
      kindEl.textContent = item.badge;

      btn.append(text, kindEl);

      btn.addEventListener("mousedown", (e) => {
        if (e.button !== 0) return;
        e.preventDefault();
        activateSuggestion(item);
      });

      suggestionsEl.appendChild(btn);
    });

    suggestionsEl.hidden = false;
    searchInput.setAttribute("aria-expanded", "true");
  }

  function scheduleSuggestions(typed, allowAutofill) {
    window.clearTimeout(suggestTimer);
    const token = ++suggestToken;

    if (!typed.trim()) {
      hideSuggestions();
      return;
    }

    suggestTimer = window.setTimeout(async () => {
      const { items, allCandidates } = await gatherSuggestions(typed);
      if (token !== suggestToken) return;
      if (document.activeElement !== searchInput) return;
      if (searchInput.value !== typed) return;

      if (
        allowAutofill &&
        allCandidates.length > 0 &&
        searchInput.selectionStart === typed.length &&
        searchInput.selectionEnd === typed.length
      ) {
        const completed = findInlineCompletion(typed, allCandidates);
        if (completed && completed.length > typed.length) {
          searchInput.value = completed;
          searchInput.setSelectionRange(typed.length, completed.length);
        }
      }

      renderSuggestions(items);
    }, 35);
  }

  searchInput.addEventListener("input", (event) => {
    syncBangBadge();
    const typed = searchInput.value;
    lastTypedRaw = typed;
    const allowAutofill =
      event.inputType === "insertText" || event.inputType === "insertCompositionText";
    scheduleSuggestions(typed, allowAutofill);
  });

  searchInput.addEventListener("keydown", (event) => {
    const hasOpenDropdown = !suggestionsEl.hidden && currentSuggestions.length > 0;

    if (event.key === "ArrowDown" && hasOpenDropdown) {
      event.preventDefault();
      if (selectedSuggestionIndex < currentSuggestions.length - 1) {
        selectedSuggestionIndex += 1;
      } else {
        selectedSuggestionIndex = -1;
      }
      updateSelectionHighlight();
      if (selectedSuggestionIndex >= 0) {
        const picked = currentSuggestions[selectedSuggestionIndex];
        searchInput.value = picked.fillText || picked.displayUrl;
      } else {
        searchInput.value = lastTypedRaw;
      }
      searchInput.setSelectionRange(searchInput.value.length, searchInput.value.length);
      syncBangBadge();
      return;
    }

    if (event.key === "ArrowUp" && hasOpenDropdown) {
      event.preventDefault();
      if (selectedSuggestionIndex > 0) {
        selectedSuggestionIndex -= 1;
      } else if (selectedSuggestionIndex === 0) {
        selectedSuggestionIndex = -1;
      } else {
        selectedSuggestionIndex = currentSuggestions.length - 1;
      }
      updateSelectionHighlight();
      if (selectedSuggestionIndex >= 0) {
        const picked = currentSuggestions[selectedSuggestionIndex];
        searchInput.value = picked.fillText || picked.displayUrl;
      } else {
        searchInput.value = lastTypedRaw;
      }
      searchInput.setSelectionRange(searchInput.value.length, searchInput.value.length);
      syncBangBadge();
      return;
    }

    if (event.key === "Tab") {
      // 1. Accept inline autofill selection if active
      if (
        searchInput.selectionStart !== null &&
        searchInput.selectionEnd !== null &&
        searchInput.selectionStart < searchInput.selectionEnd &&
        searchInput.selectionEnd === searchInput.value.length
      ) {
        event.preventDefault();
        const accepted = searchInput.value;
        lastTypedRaw = accepted;
        searchInput.setSelectionRange(accepted.length, accepted.length);
        scheduleSuggestions(accepted, false);
        return;
      }

      // 2. Otherwise complete from highlighted (or top) suggestion
      if (hasOpenDropdown) {
        event.preventDefault();
        const target =
          selectedSuggestionIndex >= 0
            ? currentSuggestions[selectedSuggestionIndex]
            : currentSuggestions[0];
        if (target.kind === "bang") {
          activateSuggestion(target);
        } else {
          searchInput.value = target.displayUrl;
          lastTypedRaw = target.displayUrl;
          searchInput.setSelectionRange(searchInput.value.length, searchInput.value.length);
          scheduleSuggestions(target.displayUrl, false);
        }
        return;
      }
    }

    if (event.key === "Escape" && !suggestionsEl.hidden) {
      event.preventDefault();
      event.stopPropagation();
      if (selectedSuggestionIndex >= 0) {
        searchInput.value = lastTypedRaw;
        syncBangBadge();
      }
      hideSuggestions();
    }
  });

  searchInput.addEventListener("focus", () => {
    if (searchInput.value.trim() && suggestionsEl.hidden) {
      lastTypedRaw = searchInput.value;
      scheduleSuggestions(searchInput.value, false);
    }
  });

  searchInput.addEventListener("blur", () => {
    window.setTimeout(() => {
      if (document.activeElement !== searchInput) {
        hideSuggestions();
      }
    }, 120);
  });

  document.addEventListener("mousedown", (event) => {
    if (searchWrap && !searchWrap.contains(event.target)) {
      hideSuggestions();
    }
  });

  document.getElementById("search-form").addEventListener("submit", (event) => {
    event.preventDefault();

    if (
      !suggestionsEl.hidden &&
      selectedSuggestionIndex >= 0 &&
      currentSuggestions[selectedSuggestionIndex]
    ) {
      activateSuggestion(currentSuggestions[selectedSuggestionIndex]);
      return;
    }

    const raw = searchInput.value.trim();
    if (!raw) return;

    hideSuggestions();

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
            favIconUrl: t.favIconUrl || "",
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
    const section = document.getElementById("pinned-section");
    const bar = document.getElementById("pinned-bar");
    const editBtn = document.getElementById("pin-edit-btn");
    if (section) section.classList.toggle("is-editing", editPins);
    editBtn.textContent = editPins ? "Done" : "Edit";
    editBtn.classList.toggle("is-active", editPins);

    bar.textContent = "";

    if (livePins.length === 0) {
      const cta = document.createElement("button");
      cta.type = "button";
      cta.className = "pill-cta";
      cta.textContent = "+ Pin a site";
      cta.addEventListener("click", () => openModal("pin"));
      bar.appendChild(cta);
      return;
    }

    livePins.forEach((pin, idx) => {
      const wrap = document.createElement("div");
      wrap.className = "pin-wrap";

      const a = document.createElement("a");
      a.className = "pin-tile";
      a.href = pin.url;
      a.title = pin.fullTitle ? `${pin.fullTitle}\n${pin.url}` : pin.url;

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
      appendPinIcon(iconBox, pin);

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
      iconBox.style.fontSize = "20px";
      iconBox.style.fontWeight = "300";

      const label = document.createElement("span");
      label.className = "pin-label";
      label.textContent = "Pin a site";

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
      pinRefreshTimer = window.setTimeout(() => {
        refreshPins();
      }, 60);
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
    const section = document.getElementById("bookmarks-section");
    const headEl = document.getElementById("bookmarks-head");
    const tabsEl = document.getElementById("bookmark-tabs");
    const listEl = document.getElementById("bookmarks-list");
    const editBtn = document.getElementById("bm-edit-btn");

    if (section) section.classList.toggle("is-editing", editBookmarks);
    if (headEl) headEl.classList.toggle("is-single-folder", bookmarkFolders.length <= 1);
    editBtn.textContent = editBookmarks ? "Done" : "Edit";
    editBtn.classList.toggle("is-active", editBookmarks);

    tabsEl.textContent = "";
    if (bookmarkFolders.length > 1) {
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
    }

    const active = bookmarkFolders.find((f) => f.id === activeFolderId) || bookmarkFolders[0];
    const items = active ? active.items : [];
    listEl.textContent = "";

    if (!items || items.length === 0) {
      const empty = document.createElement("div");
      empty.className = "bm-empty";

      const cta = document.createElement("button");
      cta.type = "button";
      cta.className = "pill-cta";
      cta.textContent = "+ Add bookmark";
      cta.addEventListener("click", () => openModal("bookmark"));

      empty.appendChild(cta);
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

      const text = document.createElement("span");
      text.className = "bm-title";
      text.textContent = item.title;

      a.appendChild(text);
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
      refreshWeather(false);
    }
  });

  // Init
  updateClock();
  window.setInterval(updateClock, 15000);
  syncEngineUI();
  refreshPins();
  refreshBookmarks();
  refreshWeather(false);
  window.setInterval(() => refreshWeather(false), WEATHER_TTL_MS);
})();
