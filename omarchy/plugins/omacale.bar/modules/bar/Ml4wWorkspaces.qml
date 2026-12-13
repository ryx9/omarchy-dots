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

          Rectangle {
            id: btnBg
            anchors.fill: parent
            radius: {
              if (root.theme.wsStyle === "classic") return Math.round(15 * Tk.roundScale)
              if (root.theme.wsStyle === "modern") return Math.round((ws.focused ? 11 : 8) * Tk.roundScale)
              return Math.round((ws.focused ? 8 : 6) * Tk.roundScale)
            }
            color: {
              if (ws.focused) return root.theme.wsActiveFill
              if (wsArea.containsMouse) return root.theme.moduleHoverFill
              return root.theme.wsInactiveFill
            }
            border.width: ws.focused ? root.theme.wsActiveBorderWidth : root.theme.wsInactiveBorderWidth
            border.color: ws.focused ? root.theme.wsActiveBorder : root.theme.wsInactiveBorder

            Behavior on color { CAnim {} }
            Behavior on border.color { CAnim {} }
            Behavior on radius { Anim { type: "fastSpatial" } }

            // Frosted top specular rim for glass/transparent active workspace pill
            Rectangle {
              visible: ws.focused && (root.theme.wsStyle === "glass" || root.theme.wsStyle === "transparent")
              anchors.top: parent.top
              anchors.left: parent.left
              anchors.right: parent.right
              anchors.topMargin: 1
              anchors.leftMargin: Math.max(3, parent.radius * 0.4)
              anchors.rightMargin: Math.max(3, parent.radius * 0.4)
              height: 1
              color: root.theme.wsActiveSpecular
            }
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

      // Active special workspace badge (e.g. scratchpad)
      Rectangle {
        visible: root.inSpecial
        anchors.verticalCenter: parent.verticalCenter
        implicitWidth: specRow.implicitWidth + Tk.px(12)
        implicitHeight: root.cellH
        radius: Math.round(8 * Tk.roundScale)
        color: Colours.m3tertiaryContainer
        border.width: 1
        border.color: Colours.m3tertiary

        Row {
          id: specRow
          anchors.centerIn: parent
          spacing: Tk.px(3)
          MIcon {
            anchors.verticalCenter: parent.verticalCenter
            text: "star"
            fill: 1
            size: Math.max(12, Tk.iconSize.small - 2)
            color: Colours.m3onTertiaryContainer
          }
          MText {
            anchors.verticalCenter: parent.verticalCenter
            text: root.specialName.replace(/^special:/, "")
            font.pointSize: Tk.body.small * 0.9
            weight: Font.Medium
            color: Colours.m3onTertiaryContainer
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
