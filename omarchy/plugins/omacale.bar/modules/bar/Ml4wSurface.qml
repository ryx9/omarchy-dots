import QtQuick
import QtQuick.Effects
import "../.."

// Theme-aware sculpted 3D surface container for floating glass bar islands
// (ml4w-glass*) and interactive hover capsules. Renders cached floating
// drop-shadow elevation, 3-stop chamfered accent bevel rim, convex pillow
// body shading, curved specular catchlight, and recessed lower depth.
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
  readonly property color fillMid: drawGlassIsland ? (theme.islandFillMid || fillTop) : fillTop
  readonly property color fillBottom: {
    if (drawGlassIsland) return theme.islandFillBottom
    return fillTop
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
  readonly property color borderMidColor: drawGlassIsland ? (theme.islandBorderMid || borderTopColor) : borderTopColor
  readonly property color borderBottomColor: drawGlassIsland ? theme.islandBorderBottom : borderTopColor

  implicitWidth: contentItem ? contentItem.implicitWidth : 0
  implicitHeight: contentItem ? contentItem.implicitHeight : 0
  default property alias contentData: container.data
  property Item contentItem: null

  // Cached floating 3D elevation drop shadow (alpha capped <= 0.22 so HyprGlass
  // 0.24 contour blur mask stays razor-clean on the island silhouette).
  Item {
    anchors.fill: parent
    visible: root.drawGlassIsland && !GameMode.enabled
    layer.enabled: visible
    layer.effect: MultiEffect {
      shadowEnabled: true
      shadowColor: root.theme.islandShadow || Qt.rgba(0, 0, 0, 1)
      shadowOpacity: root.theme.islandShadowOpacity !== undefined ? root.theme.islandShadowOpacity : 0.22
      shadowBlur: 0.52
      shadowVerticalOffset: 3
      shadowHorizontalOffset: 0
    }

    Rectangle {
      anchors.fill: parent
      radius: root.cornerRadius
      color: root.fillMid
    }
  }

  // Sculpted 3D chamfered frame + convex pillow body
  Rectangle {
    id: frameRect
    anchors.fill: parent
    visible: root.drawGlassIsland || root.drawCapsule || root.drawHoverChip || (root.theme.useFullStrip && root.hovered)
    radius: root.cornerRadius
    color: "transparent"

    // 3-stop chamfered outer bezel (bright lit top lip -> tinted mid -> grounded bottom edge)
    Rectangle {
      id: borderFill
      anchors.fill: parent
      radius: root.cornerRadius
      visible: root.borderPx > 0
      gradient: Gradient {
        GradientStop { position: 0.0; color: root.borderTopColor }
        GradientStop { position: 0.48; color: root.borderMidColor }
        GradientStop { position: 1.0; color: root.borderBottomColor }
      }
      Behavior on opacity { Anim { type: "effects" } }
    }

    // Inner 3D sculpted pillow body inset by borderPx
    Rectangle {
      id: innerFill
      anchors.fill: parent
      anchors.margins: root.borderPx
      radius: Math.max(0, root.cornerRadius - root.borderPx)
      clip: true
      gradient: Gradient {
        GradientStop { position: 0.0; color: root.fillTop }
        GradientStop { position: 0.46; color: root.fillMid }
        GradientStop { position: 1.0; color: root.fillBottom }
      }

      // Soft upper bevel light wash (creates convex 3D glass curvature)
      Rectangle {
        visible: root.drawGlassIsland
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        height: Math.max(4, Math.round(parent.height * 0.26))
        gradient: Gradient {
          GradientStop { position: 0.0; color: root.theme.islandTopGlow || Qt.rgba(1, 1, 1, 0.12) }
          GradientStop { position: 1.0; color: "transparent" }
        }
      }

      // Curved horizontal-gradient top specular catchlight along the upper crest
      Rectangle {
        visible: root.drawGlassIsland
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.leftMargin: Math.max(6, Math.round(parent.radius * 0.42))
        anchors.rightMargin: Math.max(6, Math.round(parent.radius * 0.42))
        height: 1
        gradient: Gradient {
          orientation: Gradient.Horizontal
          GradientStop { position: 0.0; color: "transparent" }
          GradientStop { position: 0.20; color: root.theme.islandSpecular }
          GradientStop { position: 0.80; color: root.theme.islandSpecular }
          GradientStop { position: 1.0; color: "transparent" }
        }
      }

      // Subtle lower recessed contact shade (gives tangible 3D pillow weight)
      Rectangle {
        visible: root.drawGlassIsland
        anchors.bottom: parent.bottom
        anchors.left: parent.left
        anchors.right: parent.right
        height: Math.max(4, Math.round(parent.height * 0.24))
        gradient: Gradient {
          GradientStop { position: 0.0; color: "transparent" }
          GradientStop { position: 1.0; color: root.theme.islandBottomShade || Qt.rgba(0, 0, 0, 0.28) }
        }
      }

      // Subtle inner bottom accent bounce hairline (machined hardware rim reflection)
      Rectangle {
        visible: root.drawGlassIsland
        anchors.bottom: parent.bottom
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottomMargin: 1
        anchors.leftMargin: Math.max(8, Math.round(parent.radius * 0.55))
        anchors.rightMargin: Math.max(8, Math.round(parent.radius * 0.55))
        height: 1
        gradient: Gradient {
          orientation: Gradient.Horizontal
          GradientStop { position: 0.0; color: "transparent" }
          GradientStop { position: 0.25; color: root.theme.islandBottomBounce || Qt.rgba(1, 1, 1, 0.14) }
          GradientStop { position: 0.75; color: root.theme.islandBottomBounce || Qt.rgba(1, 1, 1, 0.14) }
          GradientStop { position: 1.0; color: "transparent" }
        }
      }

      // Extra frosted corner glow for ml4w-transparent
      Rectangle {
        visible: root.drawGlassIsland && root.theme.family === "transparent"
        anchors.fill: parent
        radius: parent.radius
        color: "transparent"
        border.width: 1
        border.color: Qt.rgba(1, 1, 1, 0.28)
      }
    }
  }

  Item {
    id: container
    anchors.fill: parent
  }
}
