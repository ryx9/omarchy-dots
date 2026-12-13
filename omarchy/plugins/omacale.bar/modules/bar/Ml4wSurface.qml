import QtQuick
import QtQuick.Effects
import "../.."

// Theme-aware ML4W surface container used either as a monolithic island
// (ml4w-glass / ml4w-transparent) or an individual module capsule
// (ml4w-modern* / ml4w-classic / ml4w-minimal).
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

  readonly property int cornerRadius: {
    if (drawGlassIsland) return Math.round(theme.islandRadius * Tk.roundScale)
    if (drawCapsule) return Math.round(theme.moduleRadius * Tk.roundScale)
    if (theme.useFullStrip && hovered) return Math.round(theme.moduleRadius * Tk.roundScale)
    return 0
  }
  readonly property int borderPx: {
    if (drawGlassIsland) return theme.islandBorderWidth
    if (drawCapsule) return theme.moduleBorderWidthEffective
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
    return "transparent"
  }
  readonly property color borderBottomColor: drawGlassIsland ? theme.islandBorderBottom : borderTopColor

  implicitWidth: contentItem ? contentItem.implicitWidth : 0
  implicitHeight: contentItem ? contentItem.implicitHeight : 0
  default property alias contentData: container.data
  property Item contentItem: null

  // Gradient border frame for glass/transparent islands or solid border for capsules
  Rectangle {
    id: frameRect
    anchors.fill: parent
    visible: root.drawGlassIsland || root.drawCapsule || (root.theme.useFullStrip && root.hovered)
    radius: root.cornerRadius
    color: "transparent"

    // Gradient rim (matches ML4W CSS linear-gradient(@primary, @on_primary) border-box)
    Rectangle {
      id: borderFill
      anchors.fill: parent
      radius: root.cornerRadius
      visible: root.borderPx > 0
      gradient: Gradient {
        GradientStop { position: 0.0; color: root.borderTopColor }
        GradientStop { position: 1.0; color: root.borderBottomColor }
      }
      Behavior on opacity { Anim { type: "effects" } }
    }

    // Inner fill inset by borderPx
    Rectangle {
      id: innerFill
      anchors.fill: parent
      anchors.margins: root.borderPx
      radius: Math.max(0, root.cornerRadius - root.borderPx)
      clip: true
      gradient: Gradient {
        GradientStop { position: 0.0; color: root.fillTop }
        GradientStop { position: 1.0; color: root.fillBottom }
      }

      // Top inner specular highlight (matches ML4W inset box-shadow sheen)
      Rectangle {
        visible: root.drawGlassIsland
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.topMargin: 1
        anchors.leftMargin: Math.max(4, parent.radius * 0.45)
        anchors.rightMargin: Math.max(4, parent.radius * 0.45)
        height: 1
        color: root.theme.islandSpecular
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
