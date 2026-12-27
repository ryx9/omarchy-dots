.pragma library

// Sculpted 3D liquid-glass top bar presets matched directly to Omacale's
// per-theme opacity & HyprGlass contour blur. Preserves exact bar layout
// (left / center / right / modern) while keeping the top bar ALWAYS dark:
// - Dark themes: calibrated per-theme smoked liquid glass with 3D chamfer bezel.
// - Light themes: rich, opaque, hue-harmonized dark 3D pills derived from the
//   theme's own palette (e.g. warm dark espresso-brown for Swamp / Rose of Dune,
//   deep mahogany for Akaito, dark indigo-slate for Catppuccin Latte) with
//   high-contrast light ink, lifted accents, luminous chamfer rim, and floating
//   elevation shadow.
var themes = [
  {
    id: "ml4w-glass",
    name: "Glass Left",
    shortDesc: "3D sculpted dark glass islands · workspaces left",
    family: "glass",
    layout: "left-ws",
    topMargin: 8,
    bottomMargin: 7,
    sideMargin: 12,
    islandRadius: 15,
    islandBorderWidth: 2,
    moduleRadius: 9,
    moduleBorderWidth: 0,
    wsStyle: "glass"
  },
  {
    id: "ml4w-glass-center",
    name: "Glass Center",
    shortDesc: "3D sculpted dark glass islands · workspaces centered",
    family: "glass",
    layout: "center-ws",
    topMargin: 8,
    bottomMargin: 7,
    sideMargin: 12,
    islandRadius: 15,
    islandBorderWidth: 2,
    moduleRadius: 9,
    moduleBorderWidth: 0,
    wsStyle: "glass"
  },
  {
    id: "ml4w-glass-right",
    name: "Glass Right",
    shortDesc: "3D sculpted dark glass islands · workspaces right",
    family: "glass",
    layout: "right-ws",
    topMargin: 8,
    bottomMargin: 7,
    sideMargin: 12,
    islandRadius: 15,
    islandBorderWidth: 2,
    moduleRadius: 9,
    moduleBorderWidth: 0,
    wsStyle: "glass"
  },
  {
    id: "masroof-minimap",
    name: "Minimap",
    shortDesc: "Flat matte bar · live workspace minimap & colored tiles",
    family: "masroof",
    layout: "center-ws",
    topMargin: 0,
    bottomMargin: 0,
    sideMargin: 0,
    islandRadius: 0,
    islandBorderWidth: 0,
    moduleRadius: 4,
    moduleBorderWidth: 0,
    wsStyle: "minimap"
  },
  {
    id: "inir-material",
    name: "iNiR",
    shortDesc: "Floating Material capsules · media pill, clock badge & icon cluster",
    family: "inir",
    layout: "center-ws",
    topMargin: 6,
    bottomMargin: 5,
    sideMargin: 10,
    islandRadius: 999,
    islandBorderWidth: 1,
    moduleRadius: 999,
    moduleBorderWidth: 0,
    wsStyle: "inir"
  }
]

function byId(id) {
  for (var i = 0; i < themes.length; i++) {
    if (themes[i].id === id) return themes[i]
  }
  return themes[1] // default: ml4w-glass-center
}

function nextId(currentId) {
  for (var i = 0; i < themes.length; i++) {
    if (themes[i].id === currentId) return themes[(i + 1) % themes.length].id
  }
  return themes[1]
}

function clamp(x, lo, hi) {
  return Math.max(lo, Math.min(hi, x))
}

function a(c, alpha) {
  return Qt.rgba(c.r, c.g, c.b, alpha)
}

function mix(c1, c2, t) {
  return Qt.rgba(
    c1.r + (c2.r - c1.r) * t,
    c1.g + (c2.g - c1.g) * t,
    c1.b + (c2.b - c1.b) * t,
    c1.a + (c2.a - c1.a) * t
  )
}

function rgbToHsl(c) {
  var r = c.r, g = c.g, b = c.b
  var max = Math.max(r, g, b)
  var min = Math.min(r, g, b)
  var h = 0, s = 0
  var l = (max + min) * 0.5
  if (max !== min) {
    var d = max - min
    s = l > 0.5 ? d / (2.0 - max - min) : d / (max + min)
    if (max === r) h = (g - b) / d + (g < b ? 6.0 : 0.0)
    else if (max === g) h = (b - r) / d + 2.0
    else h = (r - g) / d + 4.0
    h /= 6.0
  }
  return { h: h, s: s, l: l }
}

function hue2rgb(p, q, t) {
  if (t < 0) t += 1.0
  if (t > 1) t -= 1.0
  if (t < 1.0 / 6.0) return p + (q - p) * 6.0 * t
  if (t < 0.5) return q
  if (t < 2.0 / 3.0) return p + (q - p) * (2.0 / 3.0 - t) * 6.0
  return p
}

function hslToRgba(h, s, l, alpha) {
  h = ((h % 1.0) + 1.0) % 1.0
  s = clamp(s, 0.0, 1.0)
  l = clamp(l, 0.0, 1.0)
  var r, g, b
  if (s === 0) {
    r = g = b = l
  } else {
    var q = l < 0.5 ? l * (1.0 + s) : l + s - l * s
    var p = 2.0 * l - q
    r = hue2rgb(p, q, h + 1.0 / 3.0)
    g = hue2rgb(p, q, h)
    b = hue2rgb(p, q, h - 1.0 / 3.0)
  }
  return Qt.rgba(r, g, b, alpha === undefined ? 1.0 : alpha)
}

// Lift a light-theme accent color so it pops crisply on an always-dark bar.
function liftForDark(c, targetL, satScale) {
  var hsl = rgbToHsl(c)
  var s = hsl.s < 0.06 ? hsl.s : clamp(hsl.s * (satScale || 0.92), 0.24, 0.82)
  var l = Math.max(hsl.l, targetL || 0.72)
  return hslToRgba(hsl.h, s, clamp(l, 0.62, 0.82), 1.0)
}

// Compute live QML tokens for sculpted 3D always-dark top bar pills.
function resolve(id, C, layoutOverride) {
  var t = byId(id)
  var layout = (layoutOverride && layoutOverride !== "auto") ? layoutOverride : t.layout
  if (layout !== "left-ws" && layout !== "center-ws" && layout !== "right-ws" && layout !== "modern")
    layout = "center-ws"

  var surfLowest = C.palette.m3surfaceContainerLowest
  var surfCont = C.palette.m3surfaceContainer
  var surfHigh = C.palette.m3surfaceContainerHigh
  var primary = C.m3primary
  var secondary = C.m3secondary
  var tertiary = C.m3tertiary
  var onSurf = C.m3onSurface
  var onSurfVar = C.m3onSurfaceVariant
  var err = C.m3error
  var white = Qt.rgba(1, 1, 1, 1)
  var black = Qt.rgba(0, 0, 0, 1)

  if (C.light) {
    // ── ALWAYS-DARK HUE-HARMONIZED 3D BAR FOR LIGHT THEMES ──────────────────
    // Extract the theme's authentic dark atmospheric hue from foreground +
    // paper background (e.g. Swamp #574736/#f1e3d1 -> rich dark espresso brown,
    // Akaito -> dark mahogany, Catppuccin Latte -> deep indigo-slate,
    // Rose Pine Dawn -> dark dusk plum, White -> sleek obsidian charcoal).
    var fgHsl = rgbToHsl(onSurf)
    var bgHsl = rgbToHsl(surfLowest)
    var priHsl = rgbToHsl(primary)

    var barH, barS
    if (fgHsl.s >= 0.08) {
      barH = fgHsl.h
      barS = clamp(fgHsl.s * 0.78 + bgHsl.s * 0.22, 0.10, 0.34)
    } else if (bgHsl.s >= 0.06) {
      barH = bgHsl.h
      barS = clamp(bgHsl.s * 0.42, 0.08, 0.24)
    } else {
      barH = priHsl.h
      barS = clamp(priHsl.s * 0.12, 0.0, 0.08)
    }

    // 3-stop sculpted convex dark pillow body (opaque over bright light themes)
    var lBodyTop = hslToRgba(barH, barS * 0.92, 0.225, 1.0)
    var lBodyMid = hslToRgba(barH, barS,        0.160, 1.0)
    var lBodyBot = hslToRgba(barH, barS * 1.08, 0.100, 1.0)

    // Luminous 3D chamfered bevel rim: blends warm/cool paper & accent hue
    // (gives warm tan-gold bevel on Swamp/RoseOfDune/Akaito, icy periwinkle on Latte)
    var isMono = bgHsl.s < 0.02 && fgHsl.s < 0.02 && priHsl.s < 0.02
    var rimH = bgHsl.s >= 0.06 ? bgHsl.h : (fgHsl.s >= 0.08 ? fgHsl.h : priHsl.h)
    var rimS = isMono ? 0.0 : (bgHsl.s >= 0.06
      ? clamp(bgHsl.s * 0.58 + barS * 0.42, 0.14, 0.44)
      : clamp(barS * 1.15 + priHsl.s * 0.25, 0.08, 0.44))
    var lRimTop = hslToRgba(rimH, rimS, 0.68, 0.90)
    var lRimMid = hslToRgba(rimH, rimS * 0.85, 0.40, 0.62)
    var lRimBot = hslToRgba(barH, barS, 0.06, 0.92)

    // High-contrast theme-temperature-matched light ink & lifted icons
    var lInk = mix(surfLowest, white, 0.54)
    var lSubInk = a(mix(surfLowest, white, 0.36), 0.72)
    var lAccent = liftForDark(primary, 0.73, 0.95)
    var lAltAccent = liftForDark(tertiary, 0.73, 0.92)
    var lUrgent = liftForDark(err, 0.68, 1.00)

    // Sculpted 3D tactile ceramic/glass keycap for the active workspace
    var wsH = barS >= 0.10 ? barH : priHsl.h
    var wsS = isMono ? 0.0 : (barS >= 0.10 ? clamp(barS * 0.94, 0.12, 0.34) : clamp(priHsl.s * 0.45, 0.08, 0.32))
    var lWsTop = hslToRgba(wsH, wsS, 0.45, 0.96)
    var lWsMid = hslToRgba(wsH, wsS, 0.35, 0.96)
    var lWsBot = hslToRgba(wsH, wsS * 1.05, 0.24, 0.98)
    var lWsBorderTop = hslToRgba(rimH, isMono ? 0.0 : clamp(rimS * 1.05, 0.14, 0.48), 0.78, 0.92)
    var lWsBorderBot = hslToRgba(barH, barS, 0.08, 0.85)

    return {
      id: t.id,
      name: t.name,
      shortDesc: t.shortDesc,
      family: "glass",
      variant: "default",
      layout: layout,
      topMargin: t.topMargin,
      bottomMargin: t.bottomMargin,
      sideMargin: t.sideMargin,
      islandRadius: t.islandRadius,
      islandBorderWidth: t.islandBorderWidth,
      moduleRadius: t.moduleRadius,
      moduleBorderWidth: t.moduleBorderWidth,
      wsStyle: "glass",

      useIslands: true,
      useFullStrip: false,
      useCapsules: false,

      barBg: "transparent",
      barBottomBorder: "transparent",

      islandFillTop: lBodyTop,
      islandFillMid: lBodyMid,
      islandFillBottom: lBodyBot,

      islandBorderTop: lRimTop,
      islandBorderMid: lRimMid,
      islandBorderBottom: lRimBot,

      islandSpecular: a(mix(white, hslToRgba(rimH, rimS, 0.82, 1.0), 0.45), 0.56),
      islandTopGlow: a(mix(white, hslToRgba(rimH, rimS, 0.78, 1.0), 0.35), 0.16),
      islandBottomShade: a(black, 0.42),
      islandBottomBounce: a(hslToRgba(rimH, rimS, 0.62, 1.0), 0.26),
      // HyprGlass layer blur is disabled on light themes, so a rich floating
      // drop shadow gives crisp 3D elevation directly over bright wallpapers.
      islandShadow: a(black, 1.0),
      islandShadowOpacity: 0.36,
      islandBodyAlpha: 1.0,
      islandBevelWidth: 2.8,
      islandExtrudePx: 2.2,
      islandShadowBlur: 9.5,
      islandShadowOffY: 3.0,
      islandRimStrength: 1.18,
      islandBodyTop: lBodyTop,
      islandBodyMid: lBodyMid,
      islandBodyBot: lBodyBot,
      islandRimColor: lRimTop,
      islandWallColor: hslToRgba(barH, barS * 1.10, 0.085, 1.0),
      islandSpecColor: mix(white, hslToRgba(rimH, rimS, 0.88, 1.0), 0.35),
      islandBounceColor: hslToRgba(rimH, rimS, 0.60, 1.0),

      // Sculpted inset 3D mini-pills for inner chips/badges/buttons
      chipBodyTop: hslToRgba(barH, barS * 0.90, 0.295, 1.0),
      chipBodyMid: hslToRgba(barH, barS,        0.215, 1.0),
      chipBodyBot: hslToRgba(barH, barS * 1.08, 0.135, 1.0),
      chipRimColor: hslToRgba(rimH, rimS * 0.92, 0.66, 1.0),
      chipWallColor: hslToRgba(barH, barS * 1.12, 0.075, 1.0),
      chipSpecColor: mix(white, hslToRgba(rimH, rimS, 0.88, 1.0), 0.30),
      chipBounceColor: hslToRgba(rimH, rimS, 0.56, 1.0),

      moduleFill: "transparent",
      moduleBorder: "transparent",
      moduleBorderWidthEffective: 0,
      moduleInk: lInk,
      moduleSubInk: lSubInk,
      moduleAccent: lAccent,
      moduleAltAccent: lAltAccent,
      moduleHoverFill: hslToRgba(wsH, wsS, 0.34, 0.42),
      moduleHoverBorder: a(lRimTop, 0.45),

      appBadgeFill: "transparent",
      appBadgeBorder: "transparent",
      appBadgeInk: lAccent,

      clockBadgeFill: "transparent",
      clockBadgeBorder: "transparent",
      clockBadgeInk: lInk,

      wsGroupFill: "transparent",
      wsGroupBorder: "transparent",
      wsInactiveFill: "transparent",
      wsInactiveBorder: "transparent",
      wsInactiveBorderWidth: 0,
      wsInactiveInk: lSubInk,
      wsOccupiedInk: lInk,

      wsActiveFill: lWsMid,
      wsActiveFillTop: lWsTop,
      wsActiveFillMid: lWsMid,
      wsActiveFillBottom: lWsBot,
      wsActiveBorder: lWsBorderTop,
      wsActiveBorderTop: lWsBorderTop,
      wsActiveBorderBottom: lWsBorderBot,
      wsActiveBorderWidth: 1,
      wsActiveSpecular: a(white, 0.68),
      wsActiveShadowOpacity: 0.44,
      wsBodyAlpha: 1.0,
      wsBevelWidth: 2.2,
      wsExtrudePx: 1.8,
      wsBodyTop: lWsTop,
      wsBodyMid: lWsMid,
      wsBodyBot: lWsBot,
      wsRimColor: lWsBorderTop,
      wsWallColor: hslToRgba(wsH, wsS * 1.12, 0.14, 1.0),
      wsSpecColor: white,
      wsBounceColor: hslToRgba(rimH, rimS, 0.68, 1.0),
      wsActiveInk: white,

      urgentColor: lUrgent,
      trayBg: "transparent"
    }
  }

  // ── DARK THEMES: CALIBRATED SMOKED 3D LIQUID GLASS ────────────────────────
  var barAlpha = Math.min(0.90, C.widgetAlpha + 0.06)
  var baseSurface = mix(surfLowest, surfCont, 0.22)

  // 3-stop sculpted convex pillow body (lit upper crown -> velvet core -> grounded under-belly)
  var bodyTop = mix(baseSurface, mix(surfHigh, primary, 0.16), 0.32)
  var bodyMid = baseSurface
  var bodyBottom = mix(baseSurface, black, 0.34)

  // 3-stop chamfered outer 3D metallic/accent bezel
  var rimTop = mix(primary, white, 0.34)
  var rimMid = mix(primary, baseSurface, 0.45)
  var rimBottom = mix(black, primary, 0.10)

  // Sculpted 3D tactile keycap active workspace pill
  var wsTop = mix(primary, white, 0.26)
  var wsMid = mix(primary, surfCont, 0.30)
  var wsBottom = mix(primary, black, 0.42)

  return {
    id: t.id,
    name: t.name,
    shortDesc: t.shortDesc,
    family: "glass",
    variant: "default",
    layout: layout,
    topMargin: t.topMargin,
    bottomMargin: t.bottomMargin,
    sideMargin: t.sideMargin,
    islandRadius: t.islandRadius,
    islandBorderWidth: t.islandBorderWidth,
    moduleRadius: t.moduleRadius,
    moduleBorderWidth: t.moduleBorderWidth,
    wsStyle: "glass",

    useIslands: true,
    useFullStrip: false,
    useCapsules: false,

    barBg: "transparent",
    barBottomBorder: "transparent",

    islandFillTop: a(bodyTop, barAlpha),
    islandFillMid: a(bodyMid, barAlpha),
    islandFillBottom: a(bodyBottom, Math.min(0.95, barAlpha + 0.06)),

    islandBorderTop: a(rimTop, 0.84),
    islandBorderMid: a(rimMid, 0.44),
    islandBorderBottom: a(rimBottom, 0.80),

    islandSpecular: a(mix(white, primary, 0.24), 0.46),
    islandTopGlow: a(mix(white, primary, 0.26), 0.14),
    islandBottomShade: a(black, 0.40),
    islandBottomBounce: a(primary, 0.24),
    // Kept <= 0.20 so shadow alpha stays below HyprGlass's 0.24 contour cutoff
    islandShadow: a(black, 1.0),
    islandShadowOpacity: 0.20,
    islandBodyAlpha: Math.min(0.88, barAlpha),
    islandBevelWidth: 2.8,
    islandExtrudePx: 2.2,
    islandShadowBlur: 8.5,
    islandShadowOffY: 3.0,
    islandRimStrength: 1.16,
    islandBodyTop: bodyTop,
    islandBodyMid: bodyMid,
    islandBodyBot: bodyBottom,
    islandRimColor: mix(primary, white, 0.28),
    islandWallColor: mix(baseSurface, black, 0.62),
    islandSpecColor: mix(white, primary, 0.20),
    islandBounceColor: mix(primary, tertiary, 0.32),

    // Sculpted inset 3D mini-pills for inner chips/badges/buttons
    chipBodyTop: mix(baseSurface, mix(surfHigh, primary, 0.22), 0.48),
    chipBodyMid: mix(baseSurface, surfHigh, 0.28),
    chipBodyBot: mix(baseSurface, black, 0.44),
    chipRimColor: mix(primary, white, 0.36),
    chipWallColor: mix(baseSurface, black, 0.72),
    chipSpecColor: mix(white, primary, 0.16),
    chipBounceColor: mix(primary, tertiary, 0.36),

    moduleFill: "transparent",
    moduleBorder: "transparent",
    moduleBorderWidthEffective: 0,
    moduleInk: onSurf,
    moduleSubInk: onSurfVar,
    moduleAccent: primary,
    moduleAltAccent: tertiary,
    moduleHoverFill: a(mix(secondary, white, 0.20), 0.20),
    moduleHoverBorder: a(mix(primary, white, 0.34), 0.34),

    appBadgeFill: "transparent",
    appBadgeBorder: "transparent",
    appBadgeInk: primary,

    clockBadgeFill: "transparent",
    clockBadgeBorder: "transparent",
    clockBadgeInk: onSurf,

    wsGroupFill: "transparent",
    wsGroupBorder: "transparent",
    wsInactiveFill: "transparent",
    wsInactiveBorder: "transparent",
    wsInactiveBorderWidth: 0,
    wsInactiveInk: onSurfVar,
    wsOccupiedInk: onSurf,

    wsActiveFill: a(wsMid, 0.52),
    wsActiveFillTop: a(wsTop, 0.58),
    wsActiveFillMid: a(wsMid, 0.48),
    wsActiveFillBottom: a(wsBottom, 0.68),
    wsActiveBorder: a(rimTop, 0.72),
    wsActiveBorderTop: a(mix(primary, white, 0.52), 0.86),
    wsActiveBorderBottom: a(black, 0.74),
    wsActiveBorderWidth: 1,
    wsActiveSpecular: a(white, 0.64),
    wsActiveShadowOpacity: 0.42,
    wsBodyAlpha: 0.94,
    wsBevelWidth: 2.2,
    wsExtrudePx: 1.8,
    wsBodyTop: wsTop,
    wsBodyMid: wsMid,
    wsBodyBot: wsBottom,
    wsRimColor: mix(primary, white, 0.48),
    wsWallColor: mix(primary, black, 0.66),
    wsSpecColor: mix(white, primary, 0.14),
    wsBounceColor: mix(primary, tertiary, 0.40),
    wsActiveInk: onSurf,

    urgentColor: err,
    trayBg: "transparent"
  }
}
