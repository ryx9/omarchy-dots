.pragma library

// Sculpted 3D liquid-glass top bar presets matched directly to Omacale's
// per-theme opacity & HyprGlass contour blur. Preserves exact bar layout
// (left / center / right / modern) while upgrading material depth with
// 3-stop chamfered bevel rims, convex pillow shading, floating elevation
// shadows, and tactile 3D keycap active workspace pills.
var themes = [
  {
    id: "ml4w-glass",
    name: "Glass Left",
    shortDesc: "3D sculpted glass islands · workspaces left",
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
    shortDesc: "3D sculpted glass islands · workspaces centered",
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
    shortDesc: "3D sculpted glass islands · workspaces right",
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

// Compute live QML tokens for sculpted 3D tactile glass pills (per-theme dark
// smoked glass / 100% solid sculpted porcelain on light themes).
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

  // Live per-theme opacity (1.0 solid on light, calibrated smoked glass on dark)
  var barAlpha = C.light ? 1.0 : Math.min(0.90, C.widgetAlpha + 0.06)
  var baseSurface = C.light
    ? mix(surfLowest, surfHigh, 0.14)
    : mix(surfLowest, surfCont, 0.22)

  // 3-stop sculpted convex pillow body (lit upper crown -> velvet core -> grounded under-belly)
  var bodyTop = C.light
    ? mix(baseSurface, white, 0.36)
    : mix(baseSurface, mix(surfHigh, primary, 0.16), 0.32)
  var bodyMid = baseSurface
  var bodyBottom = C.light
    ? mix(baseSurface, mix(onSurf, primary, 0.22), 0.10)
    : mix(baseSurface, black, 0.34)

  // 3-stop chamfered outer 3D metallic/accent bezel (bright top catchlight -> mid -> deep bottom lip)
  var rimTop = C.light
    ? mix(primary, white, 0.24)
    : mix(primary, white, 0.34)
  var rimMid = C.light
    ? mix(primary, onSurf, 0.18)
    : mix(primary, baseSurface, 0.45)
  var rimBottom = C.light
    ? mix(onSurf, black, 0.35)
    : mix(black, primary, 0.10)

  // Sculpted 3D tactile keycap active workspace pill
  var wsTop = C.light
    ? mix(primary, white, 0.38)
    : mix(primary, white, 0.26)
  var wsMid = C.light
    ? mix(primary, surfHigh, 0.22)
    : mix(primary, surfCont, 0.30)
  var wsBottom = C.light
    ? mix(primary, onSurf, 0.20)
    : mix(primary, black, 0.42)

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

    // Sculpted 3D pillow body gradient
    islandFillTop: a(bodyTop, barAlpha),
    islandFillMid: a(bodyMid, barAlpha),
    islandFillBottom: a(bodyBottom, C.light ? 1.0 : Math.min(0.95, barAlpha + 0.06)),

    // 3D chamfered outer bezel gradient (luminous accent top rim -> grounded bottom bezel)
    islandBorderTop: a(rimTop, C.light ? 0.70 : 0.84),
    islandBorderMid: a(rimMid, C.light ? 0.42 : 0.44),
    islandBorderBottom: a(rimBottom, C.light ? 0.38 : 0.80),

    // Inner glass specular & depth layers
    islandSpecular: a(mix(white, primary, 0.24), C.light ? 0.82 : 0.46),
    islandTopGlow: a(mix(white, primary, 0.26), C.light ? 0.36 : 0.14),
    islandBottomShade: a(black, C.light ? 0.12 : 0.40),
    islandBottomBounce: a(primary, C.light ? 0.20 : 0.24),
    // Kept <= 0.22 so shadow alpha stays below HyprGlass's 0.24 contour cutoff
    islandShadow: a(black, 1.0),
    islandShadowOpacity: C.light ? 0.20 : 0.22,

    moduleFill: "transparent",
    moduleBorder: "transparent",
    moduleBorderWidthEffective: 0,
    moduleInk: onSurf,
    moduleSubInk: onSurfVar,
    moduleAccent: primary,
    moduleAltAccent: tertiary,
    moduleHoverFill: a(mix(secondary, white, C.light ? 0.12 : 0.20), C.light ? 0.22 : 0.20),
    moduleHoverBorder: a(mix(primary, white, 0.34), C.light ? 0.28 : 0.34),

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

    // Tactile 3D raised keycap for the active workspace (sculpted glass button)
    wsActiveFill: a(wsMid, C.light ? 0.36 : 0.52),
    wsActiveFillTop: a(wsTop, C.light ? 0.52 : 0.58),
    wsActiveFillMid: a(wsMid, C.light ? 0.38 : 0.48),
    wsActiveFillBottom: a(wsBottom, C.light ? 0.34 : 0.68),
    wsActiveBorder: a(rimTop, C.light ? 0.62 : 0.72),
    wsActiveBorderTop: a(mix(primary, white, 0.52), C.light ? 0.80 : 0.86),
    wsActiveBorderBottom: a(black, C.light ? 0.30 : 0.74),
    wsActiveBorderWidth: 1,
    wsActiveSpecular: a(white, C.light ? 0.82 : 0.64),
    wsActiveShadowOpacity: C.light ? 0.24 : 0.38,
    wsActiveInk: onSurf,

    urgentColor: err,
    trayBg: "transparent"
  }
}
