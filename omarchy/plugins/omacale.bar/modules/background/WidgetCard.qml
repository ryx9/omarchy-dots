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

  // Base surface color slightly lifted on light themes so frosted cards read
  // cleanly over parchment/bright wallpapers without feeling heavy.
  readonly property color baseSurface: Colours.light
    ? Colours.mix(Colours.palette.m3surfaceContainerLowest, Colours.palette.m3surfaceContainerHigh, 0.18)
    : Colours.palette.m3surfaceContainer

  readonly property color rimColor: {
    const base = Colours.light ? Colours.m3outlineVariant : Colours.m3outline
    if (isMinimal) return "transparent"
    const a = isOutline
      ? (hovered ? 0.50 : 0.30)
      : (Colours.light ? (hovered ? 0.44 : 0.28) : (hovered ? 0.38 : 0.22))
    return Qt.rgba(base.r, base.g, base.b, a)
  }

  readonly property color fillColor: {
    if (isMinimal) return "transparent"
    const a = isOutline ? 0.10 : Math.max(0.08, Math.min(1, plateOpacity))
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
      shadowOpacity: Colours.light ? root.shadowOpacity * 0.55 : root.shadowOpacity
      shadowBlur: Math.min(1.0, root.shadowBlur + 0.12)
      shadowVerticalOffset: Math.round(2 * root.widgetScale)
      shadowHorizontalOffset: 0
    }

    Rectangle {
      anchors.fill: parent
      radius: root.cornerRadius
      color: root.fillColor
      border.width: root.isMinimal ? 0 : 1
      border.color: root.rimColor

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
