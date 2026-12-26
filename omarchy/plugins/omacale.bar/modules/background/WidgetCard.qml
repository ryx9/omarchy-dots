import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import "../.."

// Reusable surface container for Omacale desktop widgets.
// Adapts live to Colours (Omarchy theme or Material dynamic palette) and supports
// three quiet styles: "glass" (frosted translucent card), "outline" (hairline
// frame over a whisper tint), and "minimal" (frameless floating typography).
Item {
  id: root

  default property alias content: inner.data
  property string widgetStyle: "glass" // glass | outline | minimal
  property real plateOpacity: 0.52
  property bool shadowEnabled: true
  property real shadowOpacity: 0.16
  property real shadowBlur: 0.35
  property real widgetScale: 1.0
  property int padX: Math.round(16 * widgetScale)
  property int padY: Math.round(13 * widgetScale)
  property real cornerRadius: Math.round(18 * widgetScale)
  property int contentSpacing: 0
  property alias hovered: hoverHandler.hovered

  readonly property bool isGlass: widgetStyle === "glass"
  readonly property bool isOutline: widgetStyle === "outline"
  readonly property bool isMinimal: widgetStyle === "minimal"

  // Base surface color tuned so glass cards hold strong contrast over both bright
  // parchment skies and dark busy artwork when paired with HyprGlass frost blur.
  readonly property color baseSurface: Colours.light
    ? Colours.mix(Colours.palette.m3surfaceContainerLowest, Colours.palette.m3surfaceContainerHigh, 0.16)
    : Colours.mix(Colours.palette.m3surfaceContainerLowest, Colours.palette.m3surfaceContainer, 0.24)

  readonly property color rimColor: {
    if (isMinimal) return "transparent"
    if (Colours.light) {
      const a = isOutline ? (hovered ? 0.36 : 0.22) : (hovered ? 0.22 : 0.13)
      return Qt.rgba(Colours.m3onSurface.r, Colours.m3onSurface.g, Colours.m3onSurface.b, a)
    }
    const accentRim = Colours.mix(Colours.m3primary, Qt.rgba(1, 1, 1, 1), 0.30)
    const a = isOutline ? (hovered ? 0.44 : 0.26) : (hovered ? 0.34 : 0.20)
    return Qt.rgba(accentRim.r, accentRim.g, accentRim.b, a)
  }

  // Keep glass cards at live per-theme translucency on dark themes (paired
  // with HyprGlass contour blur) and fully opaque 1.0 on all light themes.
  readonly property color fillColor: {
    if (isMinimal) return "transparent"
    if (isOutline) return Qt.rgba(baseSurface.r, baseSurface.g, baseSurface.b, Colours.light ? 1.0 : 0.16)
    const a = Colours.light ? 1.0 : Colours.widgetAlpha
    return Qt.rgba(baseSurface.r, baseSurface.g, baseSurface.b, a)
  }

  implicitWidth: inner.implicitWidth + padX * 2
  implicitHeight: inner.implicitHeight + padY * 2

  HoverHandler { id: hoverHandler }

  Item {
    anchors.fill: parent
    layer.enabled: root.shadowEnabled && !root.isMinimal && !GameMode.enabled
    layer.effect: MultiEffect {
      shadowEnabled: true
      shadowColor: Colours.m3shadow
      // Capped softly so shadow alpha remains below HyprGlass's 0.24 contour cutoff.
      shadowOpacity: Math.min(0.18, Colours.light ? root.shadowOpacity * 0.65 : root.shadowOpacity)
      shadowBlur: Math.min(1.0, root.shadowBlur + 0.15)
      shadowVerticalOffset: Math.round(2 * root.widgetScale)
      shadowHorizontalOffset: 0
    }

    Rectangle {
      anchors.fill: parent
      radius: root.cornerRadius
      color: root.fillColor
      border.width: root.isMinimal ? 0 : 1
      border.color: root.rimColor

      // Whisper top-lit glass sheen inside card edge (matches top bar lighting)
      Rectangle {
        visible: root.isGlass && !Colours.light
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.topMargin: 1
        anchors.leftMargin: Math.max(8, Math.round(root.cornerRadius * 0.55))
        anchors.rightMargin: Math.max(8, Math.round(root.cornerRadius * 0.55))
        height: 1
        color: Qt.alpha(Colours.mix(Colours.m3primary, Qt.rgba(1, 1, 1, 1), 0.45), 0.20)
      }

      Behavior on color { CAnim {} }
      Behavior on border.color { CAnim {} }
    }
  }

  ColumnLayout {
    id: inner
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.top: parent.top
    anchors.bottom: parent.bottom
    anchors.leftMargin: root.padX
    anchors.rightMargin: root.padX
    anchors.topMargin: root.padY
    anchors.bottomMargin: root.padY
    spacing: root.contentSpacing
  }
}
