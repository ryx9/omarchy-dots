.pragma library

// Glass-only top bar presets matched directly to Omacale's desktop widget
// surfaces and HyprGlass contour blur. Users switch layout (left / center /
// right / modern) while the material stays unified across bar and widgets.
var themes = [
  {
    id: "ml4w-glass",
    name: "Glass Left",
    shortDesc: "Frosted glass islands · workspaces left",
    family: "glass",
    layout: "left-ws",
    topMargin: 8,
    bottomMargin: 4,
    sideMargin: 12,
    islandRadius: 14,
    islandBorderWidth: 1,
    moduleRadius: 9,
    moduleBorderWidth: 0,
    wsStyle: "glass"
  },
  {
    id: "ml4w-glass-center",
    name: "Glass Center",
    shortDesc: "Frosted glass islands · workspaces centered",
    family: "glass",
    layout: "center-ws",
    topMargin: 8,
    bottomMargin: 4,
    sideMargin: 12,
    islandRadius: 14,
    islandBorderWidth: 1,
    moduleRadius: 9,
    moduleBorderWidth: 0,
    wsStyle: "glass"
  },
  {
    id: "ml4w-glass-right",
    name: "Glass Right",
    shortDesc: "Frosted glass islands · workspaces right",
    family: "glass",
    layout: "right-ws",
    topMargin: 8,
    bottomMargin: 4,
    sideMargin: 12,
    islandRadius: 14,
    islandBorderWidth: 1,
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

// Compute live QML tokens matching WidgetCard.qml exactly (0.7 dark / 1.0 light).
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

  // Identical base surface & live per-theme opacity formula as WidgetCard.qml
  var barAlpha = C.light ? 1.0 : C.widgetAlpha
  var baseSurface = C.light
    ? mix(surfLowest, surfHigh, 0.16)
    : mix(surfLowest, surfCont, 0.72)
  var rimBase = C.light ? onSurf : white
  var rimAlpha = C.light ? 0.15 : 0.16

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

    islandFillTop: a(baseSurface, barAlpha),
    islandFillBottom: a(baseSurface, barAlpha),
    islandBorderTop: a(rimBase, rimAlpha),
    islandBorderBottom: a(rimBase, rimAlpha),
    islandSpecular: a(white, C.light ? 0.55 : 0.16),
    islandShadow: a(C.m3shadow, C.light ? 0.12 : 0.18),

    moduleFill: "transparent",
    moduleBorder: "transparent",
    moduleBorderWidthEffective: 0,
    moduleInk: onSurf,
    moduleSubInk: onSurfVar,
    moduleAccent: primary,
    moduleAltAccent: tertiary,
    moduleHoverFill: a(secondary, 0.18),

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
    wsActiveFill: a(primary, C.light ? 0.22 : 0.28),
    wsActiveBorder: "transparent",
    wsActiveBorderWidth: 0,
    wsActiveSpecular: a(white, C.light ? 0.5 : 0.35),
    wsActiveInk: onSurf,

    urgentColor: err,
    trayBg: "transparent"
  }
}
