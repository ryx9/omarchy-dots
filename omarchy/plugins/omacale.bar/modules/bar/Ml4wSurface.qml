import QtQuick
import "../.."

// Physically inspired 3D surface container for floating glass bar islands
// (ml4w-glass*) and interactive hover capsules. Renders a true GLSL SDF
// pill shader (shaders/pill3d.frag.qsb) with analytic 3D surface normals,
// machined chamfered bezel + crystal seating groove, downward 3D side-wall
// extrusion skirt, GGX specular + Fresnel reflections, lower bounce light,
// and an unclipped analytical cast shadow inside a padded quad.
Item {
  id: root

  required property var theme
  // "island" | "module" | "badge"
  property string role: "module"
  // "default" | "app" | "clock"
  property string badgeKind: "default"
  property bool active: false
  property bool hovered: false

  readonly property bool isIslandRole: role === "island"
  readonly property bool drawGlassIsland: isIslandRole && theme.useIslands
  readonly property bool drawCapsule: !isIslandRole && theme.useCapsules
  readonly property bool drawHoverChip: !isIslandRole && !drawCapsule && hovered

  readonly property int cornerRadius: {
    if (drawGlassIsland) return Math.round(theme.islandRadius * Tk.roundScale)
    if (drawCapsule || drawHoverChip) return Math.round(theme.moduleRadius * Tk.roundScale)
    if (theme.useFullStrip && hovered) return Math.round(theme.moduleRadius * Tk.roundScale)
    return 0
  }
  readonly property int borderPx: {
    if (drawGlassIsland) return theme.islandBorderWidth
    if (drawCapsule) return theme.moduleBorderWidthEffective
    if (drawHoverChip) return 1
    return 0
  }

  readonly property color fillTop: {
    if (drawGlassIsland) return theme.islandFillTop
    if (drawCapsule) {
      if (badgeKind === "app") return theme.appBadgeFill
      if (badgeKind === "clock") return theme.clockBadgeFill
      return theme.moduleFill
    }
    return hovered ? theme.moduleHoverFill : "transparent"
  }
  readonly property color borderTopColor: {
    if (drawGlassIsland) return theme.islandBorderTop
    if (drawCapsule) {
      if (badgeKind === "app") return theme.appBadgeBorder
      if (badgeKind === "clock") return theme.clockBadgeBorder
      return theme.moduleBorder
    }
    if (drawHoverChip) return theme.moduleHoverBorder || "transparent"
    return "transparent"
  }

  // Padding around the shader quad so cast shadow + extrusion skirt fade cleanly
  // to exact zero without any rectangular FBO clipping artifact.
  // shadowOffY (3.0) + extrudePx*0.45 (0.99) + shadowBlur (9.5) = 13.49 < 17
  readonly property real shPad: 17
  readonly property bool chipLifted: hovered || active

  implicitWidth: contentItem ? contentItem.implicitWidth : 0
  implicitHeight: contentItem ? contentItem.implicitHeight : 0
  default property alias contentData: container.data
  property Item contentItem: null

  // Real 3D SDF pill shader for floating bar islands (unclipped padded quad)
  ShaderEffect {
    id: pillShader
    visible: root.drawGlassIsland && root.width > 0 && root.height > 0
    x: -root.shPad
    y: -root.shPad
    width: root.width + root.shPad * 2
    height: root.height + root.shPad * 2

    readonly property vector2d res: Qt.vector2d(width, height)
    readonly property vector2d pillSize: Qt.vector2d(root.width, root.height)
    readonly property vector2d pillCenter: Qt.vector2d(root.shPad + root.width * 0.5, root.shPad + root.height * 0.5 - 0.8)

    readonly property real radius: root.cornerRadius
    readonly property real bevelWidth: root.theme.islandBevelWidth !== undefined ? root.theme.islandBevelWidth : 2.8
    readonly property real extrudePx: GameMode.enabled ? 0.0 : (root.theme.islandExtrudePx !== undefined ? root.theme.islandExtrudePx : 2.2)
    readonly property real bodyAlpha: root.theme.islandBodyAlpha !== undefined ? root.theme.islandBodyAlpha : 0.85

    readonly property real shadowAlpha: GameMode.enabled ? 0.0 : (root.theme.islandShadowOpacity !== undefined ? root.theme.islandShadowOpacity : 0.20)
    readonly property real shadowBlur: root.theme.islandShadowBlur !== undefined ? root.theme.islandShadowBlur : 9.5
    readonly property real shadowOffY: root.theme.islandShadowOffY !== undefined ? root.theme.islandShadowOffY : 3.0
    readonly property real isKeycap: 0.0

    readonly property color colTop: root.theme.islandBodyTop || root.theme.islandFillTop
    readonly property color colMid: root.theme.islandBodyMid || root.theme.islandFillMid || colTop
    readonly property color colBot: root.theme.islandBodyBot || root.theme.islandFillBottom

    readonly property color colRim: root.theme.islandRimColor || root.theme.islandBorderTop
    readonly property color colSpec: root.theme.islandSpecColor || root.theme.islandSpecular
    readonly property color colBounce: root.theme.islandBounceColor || root.theme.islandBottomBounce
    readonly property color colWall: root.theme.islandWallColor || Qt.rgba(0.02, 0.03, 0.04, 1.0)
    readonly property color colShadow: root.theme.islandShadow || Qt.rgba(0, 0, 0, 1.0)

    readonly property real rimStrength: root.theme.islandRimStrength !== undefined ? root.theme.islandRimStrength : 1.15
    readonly property real specPower: 1.0
    readonly property real pad0: 0.0
    readonly property real pad1: 0.0

    fragmentShader: Qt.resolvedUrl("../../shaders/pill3d.frag.qsb")
  }

  // Clean, simple inner surface: completely transparent at rest inside the 3D
  // islands so icons and text breathe without nested chrome bubbles; shows a
  // subtle soft capsule on hover or when active.
  Rectangle {
    anchors.fill: parent
    visible: !root.drawGlassIsland && (root.drawCapsule || root.chipLifted)
    radius: Math.round(root.theme.moduleRadius * Tk.roundScale)
    color: root.drawCapsule
      ? root.fillTop
      : (root.active ? Qt.alpha(root.theme.moduleAccent, 0.22) : root.theme.moduleHoverFill)
    border.width: root.drawCapsule
      ? root.borderPx
      : (root.chipLifted ? 1 : 0)
    border.color: root.drawCapsule
      ? root.borderTopColor
      : (root.active ? Qt.alpha(root.theme.moduleAccent, 0.50) : (root.theme.moduleHoverBorder || "transparent"))
    opacity: root.drawCapsule || root.chipLifted ? 1.0 : 0.0

    Behavior on opacity { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
    Behavior on color { CAnim {} }
    Behavior on border.color { CAnim {} }
  }

  Item {
    id: container
    anchors.fill: parent
  }
}
