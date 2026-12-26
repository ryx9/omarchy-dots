import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import "../.."

// ML4W-styled horizontal workspaces module.
// Renders numbers (1..N) or expressive shapes with authentic ML4W expanding
// active pill, 2px modern capsules, classic pill strip, or frosted glass sheen.
Item {
  id: root

  required property var screen
  required property var theme
  property bool iconsFit: true

  readonly property var monitor: Hyprland.monitorFor(screen)
  readonly property var cfg: Config.o.bar.workspaces
  readonly property var ml4wCfg: Config.o.bar.ml4w
  readonly property int shown: Math.max(1, cfg.shown)
  readonly property int activeId: monitor && monitor.activeWorkspace ? monitor.activeWorkspace.id : 1
  readonly property int groupOffset: Math.floor((activeId - 1) / shown) * shown
  readonly property bool useShapes: ml4wCfg.workspaceStyle === "shapes"

  readonly property var focusedShapes: ["slanted", "oval", "pill", "triangle", "arrow", "diamond", "pentagon", "gem",
    "verySunny", "sunny", "cookie4", "cookie6", "cookie7", "cookie9", "cookie12", "clover4", "softBurst", "ghostish"]

  readonly property var special: monitor && monitor.lastIpcObject ? monitor.lastIpcObject.specialWorkspace : null
  readonly property string specialName: special && special.name ? special.name : ""
  readonly property bool inSpecial: specialName !== ""

  readonly property int cellH: Math.max(22, Tk.ml4wBarInner - Tk.px(8))
  readonly property int outerPad: theme.wsStyle === "classic" ? Tk.px(4) : theme.useCapsules ? 0 : Tk.px(3)
  readonly property int btnGap: theme.wsStyle === "modern" ? Tk.px(5) : Tk.px(4)

  implicitWidth: bgBox.implicitWidth
  implicitHeight: Tk.ml4wBarInner

  function navItems() {
    const out = []
    for (let i = 0; i < rep.count; i++) {
      const it = rep.itemAt(i)
      if (it) out.push(it)
    }
    return out
  }

  function wsObject(id) {
    const v = Hyprland.workspaces.values
    for (let i = 0; i < v.length; i++) if (v[i].id === id) return v[i]
    return null
  }

  function scroll(dy) {
    if (!Config.o.bar.scroll.workspaces) return
    if (inSpecial) Sys.toggleSpecial(specialName.replace(/^special:/, ""))
    else if (dy < 0 || activeId > 1) Sys.workspace(dy > 0 ? "r-1" : "r+1")
  }

  Connections {
    target: Hyprland
    function onRawEvent(e) {
      const n = e.name
      if (n.endsWith("v2")) return
      if (["workspace", "moveworkspace", "activespecial", "focusedmon"].indexOf(n) >= 0) {
        Hyprland.refreshWorkspaces()
        Hyprland.refreshMonitors()
      } else if (["openwindow", "closewindow", "movewindow", "windowtitle"].indexOf(n) >= 0) {
        Hyprland.refreshToplevels()
        Hyprland.refreshWorkspaces()
      }
    }
  }
  Component.onCompleted: {
    Hyprland.refreshToplevels()
    Hyprland.refreshMonitors()
  }

  Rectangle {
    id: bgBox
    anchors.verticalCenter: parent.verticalCenter
    implicitWidth: wsRow.implicitWidth + root.outerPad * 2
    implicitHeight: root.theme.wsStyle === "classic" ? root.cellH + Tk.px(6) : root.cellH + Tk.px(2)
    radius: root.theme.wsStyle === "classic" ? Math.round(15 * Tk.roundScale) : Math.round(8 * Tk.roundScale)
    color: root.theme.wsStyle === "classic" ? root.theme.wsGroupFill : "transparent"

    Row {
      id: wsRow
      anchors.centerIn: parent
      spacing: root.btnGap

      Repeater {
        id: rep
        model: root.shown

        Item {
          id: ws
          required property int index
          readonly property int wsId: root.groupOffset + index + 1
          readonly property var obj: root.wsObject(wsId)
          readonly property var toplevels: obj && obj.toplevels ? obj.toplevels.values : []
          readonly property bool occupied: toplevels.length > 0
          readonly property bool focused: wsId === root.activeId && !root.inSpecial
          readonly property bool hasWindows: occupied && root.iconsFit && root.cfg.showWindows && root.cfg.maxWindowIcons > 0
          readonly property int minBtnW: focused
            ? (root.theme.wsStyle === "classic" ? Tk.px(40) : Tk.px(34))
            : Tk.px(24)

          implicitWidth: Math.max(minBtnW, innerRow.implicitWidth + Tk.px(focused ? 12 : 8))
          implicitHeight: root.cellH
          Behavior on implicitWidth { Anim { type: "fastSpatial" } }

          function pickShape() {
            shape.shape = focused ? root.focusedShapes[Math.floor(Math.random() * root.focusedShapes.length)]
                                  : (occupied ? "square" : "circle")
          }
          onFocusedChanged: pickShape()
          onOccupiedChanged: if (!focused) pickShape()
          Component.onCompleted: pickShape()

          // Sculpted 3D tactile dome keycap + unclipped cast shadow for EVERY workspace pill
          ShaderEffect {
            id: wsKeycap
            // shadowOffY (2.0) + extrudePx*0.45 (0.81) + shadowBlur (5.0) = 7.81 < 11
            readonly property real pad: 11
            readonly property bool lifted: ws.focused || wsArea.containsMouse
            visible: ws.width > 0 && ws.height > 0
            x: -pad
            y: -pad
            width: ws.width + pad * 2
            height: ws.height + pad * 2

            readonly property vector2d res: Qt.vector2d(width, height)
            readonly property vector2d pillSize: Qt.vector2d(ws.width, ws.height)
            readonly property vector2d pillCenter: Qt.vector2d(
              pad + ws.width * 0.5,
              pad + ws.height * 0.5 - (ws.focused ? 0.6 : wsArea.containsMouse ? 0.45 : 0.25)
            )

            readonly property real radius: btnBg.radius
            property real bevelWidth: ws.focused
              ? (root.theme.wsBevelWidth !== undefined ? root.theme.wsBevelWidth : 2.2)
              : (wsArea.containsMouse ? 1.75 : 1.35)
            property real extrudePx: GameMode.enabled ? 0.0 : (ws.focused
              ? (root.theme.wsExtrudePx !== undefined ? root.theme.wsExtrudePx : 1.8)
              : (wsArea.containsMouse ? 1.25 : ws.occupied ? 0.90 : 0.65))
            property real bodyAlpha: ws.focused
              ? (root.theme.wsBodyAlpha !== undefined ? root.theme.wsBodyAlpha : 0.94)
              : (wsArea.containsMouse ? 0.72 : ws.occupied ? 0.46 : 0.28)

            property real shadowAlpha: GameMode.enabled ? 0.0 : (ws.focused
              ? (root.theme.wsActiveShadowOpacity !== undefined ? root.theme.wsActiveShadowOpacity : 0.42)
              : (wsArea.containsMouse ? 0.26 : ws.occupied ? 0.16 : 0.09))
            readonly property real shadowBlur: ws.focused ? 5.0 : 3.2
            readonly property real shadowOffY: ws.focused ? 2.0 : 1.1
            readonly property real isKeycap: 1.0

            readonly property color colTop: ws.focused
              ? (root.theme.wsBodyTop || root.theme.wsActiveFillTop || root.theme.wsActiveFill)
              : (root.theme.chipBodyTop || root.theme.islandBodyTop)
            readonly property color colMid: ws.focused
              ? (root.theme.wsBodyMid || root.theme.wsActiveFillMid || root.theme.wsActiveFill)
              : (root.theme.chipBodyMid || root.theme.islandBodyMid)
            readonly property color colBot: ws.focused
              ? (root.theme.wsBodyBot || root.theme.wsActiveFillBottom || root.theme.wsActiveFill)
              : (root.theme.chipBodyBot || root.theme.islandBodyBot)

            readonly property color colRim: ws.focused
              ? (root.theme.wsRimColor || root.theme.wsActiveBorderTop || root.theme.wsActiveBorder)
              : (root.theme.chipRimColor || root.theme.islandRimColor)
            readonly property color colSpec: ws.focused
              ? (root.theme.wsSpecColor || root.theme.wsActiveSpecular)
              : (root.theme.chipSpecColor || root.theme.islandSpecColor)
            readonly property color colBounce: ws.focused
              ? (root.theme.wsBounceColor || root.theme.wsRimColor || root.theme.wsActiveBorder)
              : (root.theme.chipBounceColor || root.theme.islandBounceColor)
            readonly property color colWall: ws.focused
              ? (root.theme.wsWallColor || Qt.rgba(0.04, 0.05, 0.06, 1.0))
              : (root.theme.chipWallColor || Qt.rgba(0.02, 0.03, 0.04, 1.0))
            readonly property color colShadow: Qt.rgba(0, 0, 0, 1.0)

            property real rimStrength: ws.focused ? 1.25 : (wsArea.containsMouse ? 0.96 : ws.occupied ? 0.65 : 0.42)
            readonly property real specPower: 1.0
            readonly property real pad0: 0.0
            readonly property real pad1: 0.0

            Behavior on bevelWidth { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
            Behavior on extrudePx { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
            Behavior on bodyAlpha { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
            Behavior on shadowAlpha { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
            Behavior on rimStrength { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }

            fragmentShader: Qt.resolvedUrl("../../shaders/pill3d.frag.qsb")
          }

          Rectangle {
            id: btnBg
            anchors.fill: parent
            radius: {
              if (root.theme.wsStyle === "classic") return Math.round(15 * Tk.roundScale)
              if (root.theme.wsStyle === "modern") return Math.round((ws.focused ? 11 : 8) * Tk.roundScale)
              return Math.round((ws.focused ? 9 : 7) * Tk.roundScale)
            }
            color: "transparent"
            border.width: 0
            border.color: "transparent"

            Behavior on radius { Anim { type: "fastSpatial" } }
          }

          Row {
            id: innerRow
            anchors.centerIn: parent
            spacing: Tk.px(3)

            MText {
              visible: !root.useShapes
              anchors.verticalCenter: parent.verticalCenter
              text: String(ws.wsId)
              font.family: Tk.clock
              font.pointSize: Tk.body.small
              weight: ws.focused ? Font.Bold : (ws.occupied ? Font.DemiBold : Font.Normal)
              color: ws.focused ? root.theme.wsActiveInk : (ws.occupied ? root.theme.wsOccupiedInk : root.theme.wsInactiveInk)
              Behavior on color { CAnim {} }
            }

            Item {
              visible: root.useShapes
              anchors.verticalCenter: parent.verticalCenter
              width: root.cellH - Tk.px(6)
              height: width
              MShape {
                id: shape
                anchors.centerIn: parent
                implicitSize: parent.width
                color: ws.focused ? root.theme.wsActiveInk : (ws.occupied ? root.theme.wsOccupiedInk : root.theme.wsInactiveInk)
                scale: ws.focused ? 0.72 : ws.occupied ? 0.42 : 0.28
                Behavior on scale { Anim {} }
              }
            }

            Repeater {
              model: ws.hasWindows ? ws.toplevels.slice(0, Math.min(3, root.cfg.maxWindowIcons)) : []
              MIcon {
                required property var modelData
                anchors.verticalCenter: parent.verticalCenter
                text: Sys.appIcon(modelData.wayland ? modelData.wayland.appId : (modelData.lastIpcObject || {}).class, "terminal")
                size: Math.max(11, Tk.iconSize.small - 2)
                color: ws.focused ? root.theme.wsActiveInk : root.theme.wsOccupiedInk
              }
            }
          }

          MouseArea {
            id: wsArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: {
              if (ws.wsId !== root.activeId) Sys.workspace(ws.wsId)
              else Sys.toggleSpecial("scratchpad")
            }
            onWheel: e => root.scroll(e.angleDelta.y)
          }
        }
      }

      // Active special workspace badge (e.g. scratchpad) with real 3D keycap shader
      Item {
        id: specBadge
        visible: root.inSpecial
        anchors.verticalCenter: parent.verticalCenter
        implicitWidth: specRow.implicitWidth + Tk.px(12)
        implicitHeight: root.cellH

        ShaderEffect {
          readonly property real pad: 10
          visible: specBadge.visible && specBadge.width > 0 && specBadge.height > 0
          x: -pad
          y: -pad
          width: specBadge.width + pad * 2
          height: specBadge.height + pad * 2

          readonly property vector2d res: Qt.vector2d(width, height)
          readonly property vector2d pillSize: Qt.vector2d(specBadge.width, specBadge.height)
          readonly property vector2d pillCenter: Qt.vector2d(pad + specBadge.width * 0.5, pad + specBadge.height * 0.5 - 0.5)

          readonly property real radius: Math.round(9 * Tk.roundScale)
          readonly property real bevelWidth: 1.9
          readonly property real extrudePx: GameMode.enabled ? 0.0 : 1.5
          readonly property real bodyAlpha: 0.90

          readonly property real shadowAlpha: GameMode.enabled ? 0.0 : 0.34
          readonly property real shadowBlur: 4.5
          readonly property real shadowOffY: 1.8
          readonly property real isKeycap: 1.0

          readonly property color colTop: Qt.lighter(root.theme.moduleAltAccent, 1.12)
          readonly property color colMid: root.theme.moduleAltAccent
          readonly property color colBot: Qt.darker(root.theme.moduleAltAccent, 1.55)
          readonly property color colRim: Qt.lighter(root.theme.moduleAltAccent, 1.45)
          readonly property color colSpec: Qt.rgba(1, 1, 1, 1)
          readonly property color colBounce: root.theme.moduleAltAccent
          readonly property color colWall: Qt.darker(root.theme.moduleAltAccent, 2.2)
          readonly property color colShadow: Qt.rgba(0, 0, 0, 1.0)

          readonly property real rimStrength: 1.15
          readonly property real specPower: 1.0
          readonly property real pad0: 0.0
          readonly property real pad1: 0.0

          fragmentShader: Qt.resolvedUrl("../../shaders/pill3d.frag.qsb")
        }

        Row {
          id: specRow
          anchors.centerIn: parent
          spacing: Tk.px(3)
          MIcon {
            anchors.verticalCenter: parent.verticalCenter
            text: "star"
            fill: 1
            size: Math.max(12, Tk.iconSize.small - 2)
            color: root.theme.wsActiveInk
          }
          MText {
            anchors.verticalCenter: parent.verticalCenter
            text: root.specialName.replace(/^special:/, "")
            font.pointSize: Tk.body.small * 0.9
            weight: Font.Medium
            color: root.theme.wsActiveInk
          }
        }
        MouseArea {
          anchors.fill: parent
          cursorShape: Qt.PointingHandCursor
          onClicked: Sys.toggleSpecial(root.specialName.replace(/^special:/, ""))
          onWheel: e => root.scroll(e.angleDelta.y)
        }
      }
    }
  }
}
