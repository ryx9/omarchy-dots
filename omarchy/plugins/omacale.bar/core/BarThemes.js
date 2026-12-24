.pragma library

// ML4W-inspired bar themes (analyzed from mylinuxforwork/dotfiles waybar/themes).
// Each preset maps onto Omacale's live Colours roles so every Omarchy theme
// dynamically recolours the bar (with signature black/white options too).
var themes = [
  {
    id: "ml4w-glass",
    name: "ML4W Glass",
    shortDesc: "Floating frosted gradient islands",
    family: "glass",
    layout: "left-ws",
    topMargin: 8,
    bottomMargin: 4,
    sideMargin: 12,
    islandRadius: 12,
    islandBorderWidth: 2,
    moduleRadius: 8,
    moduleBorderWidth: 0,
    wsStyle: "glass"
  },
  {
    id: "ml4w-glass-center",
    name: "ML4W Glass Center",
    shortDesc: "Frosted glass islands · workspaces centered",
    family: "glass",
    layout: "center-ws",
    topMargin: 8,
    bottomMargin: 4,
    sideMargin: 12,
    islandRadius: 12,
    islandBorderWidth: 2,
    moduleRadius: 8,
    moduleBorderWidth: 0,
    wsStyle: "glass"
  },
  {
    id: "ml4w-transparent",
    name: "ML4W Transparent",
    shortDesc: "Crystal-clear specular-rim glass islands",
    family: "transparent",
    layout: "left-ws",
    topMargin: 8,
    bottomMargin: 4,
    sideMargin: 12,
    islandRadius: 12,
    islandBorderWidth: 1,
    moduleRadius: 8,
    moduleBorderWidth: 0,
    wsStyle: "transparent"
  },
  {
    id: "ml4w-transparent-center",
    name: "ML4W Transparent Center",
    shortDesc: "Clear specular islands · workspaces centered",
    family: "transparent",
    layout: "center-ws",
    topMargin: 8,
    bottomMargin: 4,
    sideMargin: 12,
    islandRadius: 12,
    islandBorderWidth: 1,
    moduleRadius: 8,
    moduleBorderWidth: 0,
    wsStyle: "transparent"
  },
  {
    id: "ml4w-modern",
    name: "ML4W Modern",
    shortDesc: "2px accent-outlined capsules & active window",
    family: "modern",
    variant: "default",
    layout: "modern",
    topMargin: 7,
    bottomMargin: 4,
    sideMargin: 10,
    islandRadius: 10,
    islandBorderWidth: 0,
    moduleRadius: 8,
    moduleBorderWidth: 2,
    wsStyle: "modern"
  },
  {
    id: "ml4w-modern-colored",
    name: "ML4W Modern Colored",
    shortDesc: "Vibrant theme-filled capsule pills",
    family: "modern",
    variant: "colored",
    layout: "modern",
    topMargin: 7,
    bottomMargin: 4,
    sideMargin: 10,
    islandRadius: 10,
    islandBorderWidth: 0,
    moduleRadius: 8,
    moduleBorderWidth: 2,
    wsStyle: "modern"
  },
  {
    id: "ml4w-modern-minimal",
    name: "ML4W Modern Minimal",
    shortDesc: "Hollow 2px outlined transparent capsules",
    family: "modern",
    variant: "minimal",
    layout: "modern",
    topMargin: 7,
    bottomMargin: 4,
    sideMargin: 10,
    islandRadius: 10,
    islandBorderWidth: 0,
    moduleRadius: 8,
    moduleBorderWidth: 2,
    wsStyle: "modern"
  },
  {
    id: "ml4w-modern-black",
    name: "ML4W Modern Black",
    shortDesc: "Deep obsidian capsules with primary highlights",
    family: "modern",
    variant: "black",
    layout: "modern",
    topMargin: 7,
    bottomMargin: 4,
    sideMargin: 10,
    islandRadius: 10,
    islandBorderWidth: 0,
    moduleRadius: 8,
    moduleBorderWidth: 2,
    wsStyle: "modern"
  },
  {
    id: "ml4w-modern-white",
    name: "ML4W Modern White",
    shortDesc: "Crisp light white capsules with dark ink",
    family: "modern",
    variant: "white",
    layout: "modern",
    topMargin: 7,
    bottomMargin: 4,
    sideMargin: 10,
    islandRadius: 10,
    islandBorderWidth: 0,
    moduleRadius: 8,
    moduleBorderWidth: 2,
    wsStyle: "modern"
  },
  {
    id: "ml4w-classic",
    name: "ML4W Classic",
    shortDesc: "High-contrast dark badges & light pill modules",
    family: "classic",
    layout: "modern",
    topMargin: 7,
    bottomMargin: 4,
    sideMargin: 10,
    islandRadius: 15,
    islandBorderWidth: 0,
    moduleRadius: 15,
    moduleBorderWidth: 0,
    wsStyle: "classic"
  },
  {
    id: "ml4w-minimal",
    name: "ML4W Minimal",
    shortDesc: "Sleek translucent full-width top bar",
    family: "minimal",
    layout: "left-ws",
    topMargin: 0,
    bottomMargin: 0,
    sideMargin: 0,
    islandRadius: 0,
    islandBorderWidth: 0,
    moduleRadius: 8,
    moduleBorderWidth: 0,
    wsStyle: "minimal"
  }
]

function byId(id) {
  for (var i = 0; i < themes.length; i++) {
    if (themes[i].id === id) return themes[i]
  }
  return themes[0]
}

function nextId(currentId) {
  for (var i = 0; i < themes.length; i++) {
    if (themes[i].id === currentId) return themes[(i + 1) % themes.length].id
  }
  return themes[0].id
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

// Compute live QML colour/style tokens for a preset from Omacale's Colours singleton.
function resolve(id, C, layoutOverride) {
  var t = byId(id)
  var layout = (layoutOverride && layoutOverride !== "auto") ? layoutOverride : t.layout

  var surf = C.m3surface
  var surfDim = C.m3surfaceDim
  var surfCont = C.m3surfaceContainer
  var surfHigh = C.m3surfaceContainerHigh
  var primary = C.m3primary
  var onPrimary = C.m3onPrimary
  var secondary = C.m3secondary
  var onSecondary = C.m3onSecondary
  var tertiary = C.m3tertiary
  var onSurf = C.m3onSurface
  var onSurfVar = C.m3onSurfaceVariant
  var err = C.m3error
  var white = Qt.rgba(1, 1, 1, 1)
  var black = Qt.rgba(0.02, 0.025, 0.035, 1)

  // Theme-driven opacity: 0.7 on all dark themes, crisp opaque 1.0 on all light themes.
  var barAlpha = C.light ? 1.0 : 0.7

  var res = {
    id: t.id,
    name: t.name,
    shortDesc: t.shortDesc,
    family: t.family,
    variant: t.variant || "default",
    layout: layout,
    topMargin: t.topMargin,
    bottomMargin: t.bottomMargin,
    sideMargin: t.sideMargin,
    islandRadius: t.islandRadius,
    islandBorderWidth: t.islandBorderWidth,
    moduleRadius: t.moduleRadius,
    moduleBorderWidth: t.moduleBorderWidth,
    wsStyle: t.wsStyle,

    // Island defaults (used by glass / transparent)
    useIslands: t.family === "glass" || t.family === "transparent",
    useFullStrip: t.family === "minimal",
    useCapsules: t.family === "modern" || t.family === "classic",

    barBg: "transparent",
    barBottomBorder: "transparent",

    islandFillTop: a(surfDim, barAlpha),
    islandFillBottom: a(mix(surf, black, C.light ? 0.0 : 0.22), barAlpha),
    islandBorderTop: a(primary, C.light ? 0.55 : 0.72),
    islandBorderBottom: a(mix(onPrimary, secondary, 0.5), C.light ? 0.35 : 0.45),
    islandSpecular: a(white, C.light ? 0.55 : 0.24),
    islandShadow: a(black, C.light ? 0.16 : 0.28),

    moduleFill: "transparent",
    moduleBorder: "transparent",
    moduleBorderWidthEffective: t.moduleBorderWidth,
    moduleInk: onSurf,
    moduleSubInk: onSurfVar,
    moduleAccent: primary,
    moduleAltAccent: tertiary,
    moduleHoverFill: a(secondary, 0.20),

    appBadgeFill: "transparent",
    appBadgeBorder: "transparent",
    appBadgeInk: tertiary,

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
    wsActiveFill: a(primary, 0.24),
    wsActiveBorder: "transparent",
    wsActiveBorderWidth: 0,
    wsActiveSpecular: a(white, 0.55),
    wsActiveInk: onSurf,

    urgentColor: err,
    trayBg: "transparent"
  }

  if (t.family === "glass") {
    res.islandFillTop = a(surf, barAlpha)
    res.islandFillBottom = a(mix(surfDim, black, C.light ? 0.0 : 0.24), barAlpha)
    res.islandBorderTop = a(primary, C.light ? 0.50 : 0.75)
    res.islandBorderBottom = a(onPrimary, C.light ? 0.32 : 0.45)
    res.islandSpecular = a(white, C.light ? 0.6 : 0.28)
    res.moduleInk = onSurf
    res.appBadgeInk = primary
    res.clockBadgeInk = onSurf
    res.wsActiveFill = a(primary, 0.28)
    res.wsActiveSpecular = a(white, 0.58)
    res.wsActiveInk = onSurf
  } else if (t.family === "transparent") {
    res.islandFillTop = a(surf, C.light ? 1.0 : 0.7)
    res.islandFillBottom = a(surfDim, C.light ? 1.0 : 0.7)
    res.islandBorderTop = a(white, C.light ? 0.45 : 0.48)
    res.islandBorderBottom = a(white, C.light ? 0.25 : 0.22)
    res.islandSpecular = a(white, C.light ? 0.62 : 0.55)
    res.moduleInk = C.light ? onSurf : white
    res.moduleSubInk = C.light ? onSurfVar : a(white, 0.78)
    res.appBadgeInk = C.light ? primary : white
    res.clockBadgeInk = C.light ? onSurf : white
    res.wsInactiveInk = C.light ? onSurfVar : a(white, 0.65)
    res.wsOccupiedInk = C.light ? onSurf : white
    res.wsActiveFill = a(primary, 0.34)
    res.wsActiveSpecular = a(white, 0.75)
    res.wsActiveInk = white
  } else if (t.family === "modern") {
    var v = t.variant || "default"
    if (v === "default") {
      res.moduleFill = a(surf, barAlpha)
      res.moduleBorder = secondary
      res.moduleInk = onSurf
      res.moduleSubInk = onSurfVar
      res.wsInactiveFill = a(surf, barAlpha)
      res.wsInactiveBorder = primary
      res.wsInactiveBorderWidth = 2
      res.wsInactiveInk = onSurfVar
      res.wsOccupiedInk = onSurf
      res.wsActiveFill = primary
      res.wsActiveBorder = primary
      res.wsActiveBorderWidth = 2
      res.wsActiveInk = onPrimary
    } else if (v === "colored") {
      res.moduleFill = a(secondary, barAlpha)
      res.moduleBorder = primary
      res.moduleInk = onSecondary
      res.moduleSubInk = a(onSecondary, 0.85)
      res.moduleAccent = onSecondary
      res.moduleAltAccent = onSecondary
      res.wsInactiveFill = a(secondary, barAlpha)
      res.wsInactiveBorder = primary
      res.wsInactiveBorderWidth = 2
      res.wsInactiveInk = a(onSecondary, 0.75)
      res.wsOccupiedInk = onSecondary
      res.wsActiveFill = primary
      res.wsActiveBorder = primary
      res.wsActiveBorderWidth = 2
      res.wsActiveInk = onPrimary
    } else if (v === "minimal") {
      res.moduleFill = a(surfDim, C.light ? 1.0 : 0.7)
      res.moduleBorder = secondary
      res.moduleInk = C.light ? onSurf : white
      res.moduleSubInk = C.light ? onSurfVar : a(white, 0.78)
      res.wsInactiveFill = a(surfDim, C.light ? 1.0 : 0.7)
      res.wsInactiveBorder = primary
      res.wsInactiveBorderWidth = 2
      res.wsInactiveInk = a(white, 0.7)
      res.wsOccupiedInk = white
      res.wsActiveFill = primary
      res.wsActiveBorder = primary
      res.wsActiveBorderWidth = 2
      res.wsActiveInk = onPrimary
    } else if (v === "black") {
      res.moduleFill = Qt.rgba(0.03, 0.035, 0.045, barAlpha)
      res.moduleBorder = a(white, 0.20)
      res.moduleInk = white
      res.moduleSubInk = Qt.rgba(0.72, 0.75, 0.80, 1)
      res.moduleAccent = primary
      res.wsInactiveFill = Qt.rgba(0.03, 0.035, 0.045, barAlpha)
      res.wsInactiveBorder = a(primary, 0.85)
      res.wsInactiveBorderWidth = 2
      res.wsInactiveInk = Qt.rgba(0.68, 0.72, 0.78, 1)
      res.wsOccupiedInk = white
      res.wsActiveFill = primary
      res.wsActiveBorder = primary
      res.wsActiveBorderWidth = 2
      res.wsActiveInk = onPrimary
    } else if (v === "white") {
      var lightInk = Qt.rgba(0.08, 0.10, 0.13, 1)
      res.moduleFill = Qt.rgba(0.97, 0.98, 0.99, barAlpha)
      res.moduleBorder = Qt.rgba(0.84, 0.87, 0.91, 1)
      res.moduleInk = lightInk
      res.moduleSubInk = Qt.rgba(0.32, 0.36, 0.42, 1)
      res.moduleAccent = primary
      res.moduleAltAccent = primary
      res.wsInactiveFill = Qt.rgba(0.97, 0.98, 0.99, barAlpha)
      res.wsInactiveBorder = primary
      res.wsInactiveBorderWidth = 2
      res.wsInactiveInk = Qt.rgba(0.38, 0.42, 0.48, 1)
      res.wsOccupiedInk = lightInk
      res.wsActiveFill = primary
      res.wsActiveBorder = primary
      res.wsActiveBorderWidth = 2
      res.wsActiveInk = onPrimary
    }
    res.appBadgeFill = res.moduleFill
    res.appBadgeBorder = res.moduleBorder
    res.appBadgeInk = res.moduleInk
    res.clockBadgeFill = res.moduleFill
    res.clockBadgeBorder = res.moduleBorder
    res.clockBadgeInk = res.moduleInk
    res.trayBg = res.moduleFill
  } else if (t.family === "classic") {
    var darkPill = mix(surfDim, primary, 0.14)
    var lightPill = mix(surfHigh, white, C.light ? 0.4 : 0.08)
    res.appBadgeFill = a(darkPill, barAlpha)
    res.appBadgeInk = onSurf
    res.clockBadgeFill = a(darkPill, barAlpha)
    res.clockBadgeInk = onSurf
    res.moduleFill = a(lightPill, barAlpha)
    res.moduleBorder = a(primary, 0.16)
    res.moduleBorderWidthEffective = 1
    res.moduleInk = onSurf
    res.moduleSubInk = onSurfVar
    res.wsGroupFill = a(darkPill, barAlpha)
    res.wsInactiveFill = a(lightPill, 0.18)
    res.wsInactiveInk = onSurfVar
    res.wsOccupiedInk = onSurf
    res.wsActiveFill = primary
    res.wsActiveInk = onPrimary
    res.trayBg = res.moduleFill
  } else if (t.family === "minimal") {
    res.barBg = C.light ? surf : Qt.rgba(surfDim.r * 0.45, surfDim.g * 0.45, surfDim.b * 0.45, 0.7)
    res.barBottomBorder = a(white, 0.09)
    res.moduleInk = C.light ? onSurf : Qt.rgba(0.94, 0.96, 0.98, 1)
    res.moduleSubInk = a(res.moduleInk, 0.72)
    res.appBadgeInk = primary
    res.clockBadgeInk = res.moduleInk
    res.wsInactiveInk = a(res.moduleInk, 0.55)
    res.wsOccupiedInk = res.moduleInk
    res.wsActiveFill = a(primary, 0.25)
    res.wsActiveInk = res.moduleInk
  }

  return res
}
