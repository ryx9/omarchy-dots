import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Services.UPower
import Quickshell.Services.Pipewire
import Quickshell.Bluetooth
import "../.."

// Floating Material-inspired capsule top bar modeled on github.com/snowarch/iNiR.
// Features:
//   - Three full-pill floating tonal groups with subtle 1px hairline outlines
//   - Left: distro logo circle + nested media capsule (art, artist/title, play/next)
//           or active window pill + overview dot circle
//   - Center: compact rounded workspace pill switcher (app icon / dot indicators)
//   - Right: quick icons, weather pill, clock pill with bright inner time badge,
//            bright Audio+Network capsule, adjustment button, and power icon
Item {
  id: root

  required property var screen
  required property var host
  required property var scope
  property bool vertical: false

  readonly property var cfg: Config.o.bar
  readonly property var ml4wCfg: Config.o.bar.ml4w
  readonly property var monitor: Hyprland.monitorFor(screen)
  readonly property int activeWsId: monitor && monitor.activeWorkspace ? monitor.activeWorkspace.id : 1
  readonly property int shownWs: Math.max(1, Math.min(8, cfg.workspaces.shown || 5))
  readonly property int groupOffset: Math.floor((activeWsId - 1) / shownWs) * shownWs
  readonly property bool groupsExpanded: false

  readonly property int barH: Math.max(28, Tk.ml4wBarInner - Tk.px(2))
  readonly property int pillH: barH - Tk.px(6)
  readonly property int topPad: Math.round(6 * Tk.uiScale)
  readonly property int sidePad: Math.round(10 * Tk.uiScale)
  implicitHeight: Tk.ml4wBarInner

  // ── Material You tonal palette derived from live Omarchy Colours
  readonly property color outerBg: Colours.light
    ? Colours.palette.m3surfaceContainerLow
    : Qt.alpha(Colours.mix(Colours.palette.m3surfaceContainerLowest, Colours.palette.m3surface, 0.50), Math.min(0.92, Math.max(0.78, Colours.widgetAlpha + 0.14)))
  readonly property color outerBorder: Colours.light
    ? Qt.alpha(Colours.m3onSurface, 0.14)
    : Qt.alpha(Colours.mix(Colours.m3primary, Qt.rgba(1, 1, 1, 1), 0.25), 0.22)
  readonly property color innerBg: Colours.light
    ? Colours.palette.m3surfaceContainerHigh
    : Qt.alpha(Colours.m3surfaceContainerHigh, 0.72)
  readonly property color brightBg: Colours.light
    ? Colours.mix(Colours.m3primary, Colours.palette.m3surfaceContainerLowest, 0.78)
    : Colours.mix(Colours.m3primary, Colours.palette.m3surfaceContainerHighest, 0.55)
  readonly property color brightInk: Colours.light ? Colours.m3onSurface : Colours.m3onPrimaryContainer
  readonly property color ink: Colours.m3onSurface
  readonly property color subInk: Colours.m3onSurfaceVariant
  readonly property color accent: Colours.m3primary

  // ── Host contract for ScreenScope.qml
  function centreOf(item) {
    if (!item) return width / 2
    return Math.round(item.mapToItem(root, item.width / 2, 0).x)
  }
  function hitX(item, x) {
    if (!item || !item.visible || item.width <= 0) return false
    const p = item.mapToItem(root, 0, 0)
    return x >= p.x - 4 && x <= p.x + item.width + 4
  }
  readonly property real dashAnchorX: {
    void(root.width)
    void(rightCapsule.x); void(rightCapsule.width)
    void(clockPill.x); void(clockPill.width)
    return clockPill && clockPill.visible ? Math.round(clockPill.mapToItem(root, clockPill.width / 2, 0).x) : -1
  }
  function clockCenterX() { return dashAnchorX }
  function statusPopouts() {
    return ["audio", "network", "bluetooth", "battery", "barThemes", "activewindow"]
  }
  function popoutCenterFor(name) {
    if (name === "barThemes" && themeBtn.visible) return centreOf(themeBtn)
    if (name === "audio" || name === "network") return centreOf(sysCluster)
    if (name === "battery" && battRow.visible) return centreOf(battRow)
    if (name === "activewindow") return centreOf(mediaPill)
    return width / 2
  }
  function popoutAt(x) {
    if (hitX(sysCluster, x)) return { name: "audio", center: centreOf(sysCluster) }
    if (battRow.visible && hitX(battRow, x)) return { name: "battery", center: centreOf(battRow) }
    if (cfg.popouts.activeWindow && Sys.activeToplevel && hitX(mediaPill, x))
      return { name: "activewindow", center: centreOf(mediaPill) }
    return null
  }
  function hoverAt(x, onBar) {}
  function handleWheel(x, dy) {
    if (hitX(centerCapsule, x)) {
      if (dy < 0 || activeWsId > 1) Sys.workspace(dy > 0 ? "r-1" : "r+1")
      return
    }
    const svc = Config.o.services
    if (x < width / 2) {
      if (cfg.scroll.volume) Quickshell.execDetached(["omarchy-audio-output-volume", (dy > 0 ? "+" : "-") + svc.volumeStep])
    } else {
      if (cfg.scroll.brightness) Quickshell.execDetached(["omarchy-brightness-display", dy > 0 ? "+" + svc.brightnessStep + "%" : svc.brightnessStep + "%-"])
    }
  }
  property bool keyMode: false
  function takeKeys() { forceActiveFocus() }

  function wsObject(id) {
    const v = Hyprland.workspaces ? Hyprland.workspaces.values : []
    for (let i = 0; i < v.length; i++) if (v[i].id === id) return v[i]
    return null
  }

  SystemClock { id: clock; precision: SystemClock.Minutes }
  PwObjectTracker { objects: [Pipewire.defaultAudioSink, Pipewire.defaultAudioSource] }

  Connections {
    target: Hyprland
    function onRawEvent(e) {
      const n = e.name
      if (n.endsWith("v2")) return
      if (["workspace", "moveworkspace", "activespecial", "focusedmon",
           "openwindow", "closewindow", "movewindow", "windowtitle"].indexOf(n) >= 0) {
        Hyprland.refreshWorkspaces()
        Hyprland.refreshToplevels()
      }
    }
  }
  Component.onCompleted: {
    Hyprland.refreshWorkspaces()
    Hyprland.refreshToplevels()
  }

  // ── LEFT CAPSULE: Logo + Media/Window pill + Overview dot
  Rectangle {
    id: leftCapsule
    anchors.left: parent.left
    anchors.leftMargin: root.sidePad
    anchors.verticalCenter: parent.verticalCenter
    height: root.barH
    width: leftRow.implicitWidth + Tk.px(6)
    radius: height / 2
    color: root.outerBg
    border.width: 1
    border.color: root.outerBorder

    Row {
      id: leftRow
      anchors.centerIn: parent
      spacing: Tk.px(5)

      // Distro logo circle
      Rectangle {
        width: root.pillH
        height: root.pillH
        radius: height / 2
        color: logoMouse.containsMouse ? root.innerBg : "transparent"
        LogoIcon {
          anchors.centerIn: parent
          width: Math.round(parent.height * 0.62)
          height: width
          value: root.cfg.logoIcon
          size: width
          colour: root.ink
        }
        MouseArea {
          id: logoMouse
          anchors.fill: parent
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          acceptedButtons: Qt.LeftButton | Qt.RightButton
          onClicked: e => root.host.toggle(e.button === Qt.RightButton ? "settings" : "launcher")
        }
      }

      // Nested Media / Active Window tonal pill
      Rectangle {
        id: mediaPill
        readonly property var player: Sys.player
        readonly property bool hasMedia: !!player && (player.trackTitle || player.isPlaying)
        readonly property string artUrl: player && player.trackArtUrl ? String(player.trackArtUrl) : ""
        readonly property string line1: hasMedia ? String(player.trackArtist || "Media") : String(Sys.activeToplevel && Sys.activeToplevel.wayland ? Sys.activeToplevel.wayland.appId : "Desktop")
        readonly property string line2: hasMedia ? String(player.trackTitle || "Unknown") : String(Sys.activeToplevel && Sys.activeToplevel.title ? Sys.activeToplevel.title : "Workspace " + root.activeWsId)

        height: root.pillH
        width: Math.min(Tk.px(230), mediaRow.implicitWidth + Tk.px(10))
        radius: height / 2
        color: root.innerBg

        Row {
          id: mediaRow
          anchors.verticalCenter: parent.verticalCenter
          anchors.left: parent.left
          anchors.leftMargin: Tk.px(3)
          spacing: Tk.px(6)

          // Circular art or app icon badge
          Rectangle {
            width: root.pillH - Tk.px(6)
            height: width
            radius: width / 2
            color: root.brightBg
            clip: true
            anchors.verticalCenter: parent.verticalCenter

            Image {
              id: artImg
              anchors.fill: parent
              visible: mediaPill.artUrl !== "" && status === Image.Ready
              source: mediaPill.artUrl
              fillMode: Image.PreserveAspectCrop
              smooth: true
            }
            MIcon {
              anchors.centerIn: parent
              visible: !artImg.visible
              text: mediaPill.hasMedia ? "music_note" : Sys.appIcon(mediaPill.line1, "desktop_windows")
              size: Math.max(11, Tk.iconSize.small - 2)
              color: root.brightInk
            }
          }

          Column {
            anchors.verticalCenter: parent.verticalCenter
            spacing: -2
            width: Math.min(Tk.px(120), Math.max(Tk.px(44), Math.max(l1.implicitWidth, l2.implicitWidth)))

            MText {
              id: l1
              width: parent.width
              text: mediaPill.line1
              font.pointSize: Math.max(7, Tk.label.small - 1)
              color: root.subInk
              elide: Text.ElideRight
            }
            MText {
              id: l2
              width: parent.width
              text: mediaPill.line2
              font.pointSize: Math.max(8, Tk.label.small)
              weight: Font.DemiBold
              color: root.ink
              elide: Text.ElideRight
            }
          }

          // Bright Play/Pause pill button when media exists
          Rectangle {
            visible: mediaPill.hasMedia
            anchors.verticalCenter: parent.verticalCenter
            width: Tk.px(26)
            height: root.pillH - Tk.px(6)
            radius: height / 2
            color: root.brightBg
            MIcon {
              anchors.centerIn: parent
              text: mediaPill.player && mediaPill.player.isPlaying ? "pause" : "play_arrow"
              size: Math.max(12, Tk.iconSize.small - 1)
              fill: 1
              color: root.brightInk
            }
            MouseArea {
              anchors.fill: parent
              cursorShape: Qt.PointingHandCursor
              onClicked: if (mediaPill.player) mediaPill.player.togglePlaying()
            }
          }

          // Skip next button when media exists
          MIcon {
            visible: mediaPill.hasMedia
            anchors.verticalCenter: parent.verticalCenter
            text: "skip_next"
            size: Math.max(13, Tk.iconSize.small)
            color: root.ink
            MouseArea {
              anchors.fill: parent
              cursorShape: Qt.PointingHandCursor
              onClicked: if (mediaPill.player && mediaPill.player.canGoNext) mediaPill.player.next()
            }
          }
        }
      }

      // Bright circular overview / dot indicator
      Rectangle {
        width: root.pillH
        height: root.pillH
        radius: height / 2
        color: dotMouse.containsMouse ? root.accent : root.brightBg
        Behavior on color { CAnim {} }
        Rectangle {
          anchors.centerIn: parent
          width: Tk.px(5)
          height: width
          radius: width / 2
          color: dotMouse.containsMouse ? Colours.m3onPrimary : root.brightInk
        }
        MouseArea {
          id: dotMouse
          anchors.fill: parent
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onClicked: root.host.toggle("overview")
        }
      }
    }
  }

  // ── CENTER CAPSULE: Clean Material workspace switcher pill
  Rectangle {
    id: centerCapsule
    anchors.centerIn: parent
    height: root.barH
    width: wsRow.implicitWidth + Tk.px(10)
    radius: height / 2
    color: root.outerBg
    border.width: 1
    border.color: root.outerBorder

    Row {
      id: wsRow
      anchors.centerIn: parent
      spacing: Tk.px(4)

      Repeater {
        model: root.shownWs
        delegate: Rectangle {
          id: wsItem
          required property int index
          readonly property int wsId: root.groupOffset + index + 1
          readonly property var obj: root.wsObject(wsId)
          readonly property var tops: obj && obj.toplevels ? obj.toplevels.values : []
          readonly property bool occupied: tops.length > 0
          readonly property bool focused: wsId === root.activeWsId
          readonly property string appId: occupied && tops[0] && tops[0].wayland ? String(tops[0].wayland.appId || "") : ""

          height: root.pillH
          width: focused ? Math.max(Tk.px(32), wsIcon.implicitWidth + Tk.px(16)) : Tk.px(22)
          radius: height / 2
          color: focused ? root.brightBg : (wsMouse.containsMouse ? root.innerBg : "transparent")
          Behavior on width { Anim { type: "fastSpatial" } }
          Behavior on color { CAnim {} }

          MIcon {
            id: wsIcon
            anchors.centerIn: parent
            visible: wsItem.focused || wsItem.occupied
            text: Sys.appIcon(wsItem.appId, wsItem.focused ? "apps" : "terminal")
            size: Math.max(11, Tk.iconSize.small - (wsItem.focused ? 1 : 2))
            color: wsItem.focused ? root.brightInk : root.ink
            opacity: wsItem.focused ? 1.0 : 0.72
          }

          Rectangle {
            visible: !wsItem.focused && !wsItem.occupied
            anchors.centerIn: parent
            width: Tk.px(5)
            height: width
            radius: width / 2
            color: root.subInk
            opacity: 0.45
          }

          MouseArea {
            id: wsMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: Sys.workspace(wsItem.wsId)
          }
        }
      }
    }
  }

  // ── RIGHT CAPSULE: Quick icons + Weather pill + Clock badge + Audio/Net pill + Adjustment + Power
  Rectangle {
    id: rightCapsule
    anchors.right: parent.right
    anchors.rightMargin: root.sidePad
    anchors.verticalCenter: parent.verticalCenter
    height: root.barH
    width: rightRow.implicitWidth + Tk.px(8)
    radius: height / 2
    color: root.outerBg
    border.width: 1
    border.color: root.outerBorder

    Row {
      id: rightRow
      anchors.centerIn: parent
      spacing: Tk.px(5)

      // Quick notifications bell
      Rectangle {
        width: root.pillH - Tk.px(2)
        height: width
        radius: height / 2
        color: bellMouse.containsMouse ? root.innerBg : "transparent"
        anchors.verticalCenter: parent.verticalCenter
        MIcon {
          anchors.centerIn: parent
          text: NotifService.dnd ? "notifications_off" : NotifService.count > 0 ? "notifications_unread" : "notifications"
          size: Math.max(12, Tk.iconSize.small - 1)
          fill: NotifService.count > 0 || NotifService.dnd ? 1 : 0
          color: NotifService.dnd ? Colours.m3error : (NotifService.count > 0 ? root.accent : root.subInk)
        }
        MouseArea {
          id: bellMouse
          anchors.fill: parent
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onClicked: root.host.toggle("sidebar")
        }
      }

      // Battery readout (compact, laptop only)
      Row {
        id: battRow
        readonly property var dev: UPower.displayDevice
        readonly property bool laptop: dev && dev.isLaptopBattery
        readonly property bool charging: dev && [UPowerDeviceState.Charging, UPowerDeviceState.FullyCharged, UPowerDeviceState.PendingCharge].indexOf(dev.state) >= 0
        visible: laptop && root.cfg.status.battery
        anchors.verticalCenter: parent.verticalCenter
        spacing: Tk.px(2)
        MIcon {
          anchors.verticalCenter: parent.verticalCenter
          text: Sys.batteryIcon(parent.dev.percentage, parent.charging)
          size: Math.max(12, Tk.iconSize.small - 1)
          fill: 1
          color: root.ink
        }
        MText {
          anchors.verticalCenter: parent.verticalCenter
          text: Math.round(parent.dev.percentage * 100) + "%"
          font.pointSize: Math.max(8, Tk.label.small)
          weight: Font.Medium
          color: root.ink
        }
      }

      // Weather pill
      Rectangle {
        visible: !!Sys.temp
        anchors.verticalCenter: parent.verticalCenter
        height: root.pillH
        width: wRow.implicitWidth + Tk.px(12)
        radius: height / 2
        color: root.innerBg
        Row {
          id: wRow
          anchors.centerIn: parent
          spacing: Tk.px(4)
          MText {
            anchors.verticalCenter: parent.verticalCenter
            text: Sys.temp
            font.pointSize: Math.max(8, Tk.label.small)
            weight: Font.Medium
            color: root.ink
          }
          MIcon {
            anchors.verticalCenter: parent.verticalCenter
            text: Sys.weatherIcon
            size: Math.max(12, Tk.iconSize.small - 1)
            color: root.accent
          }
        }
        MouseArea {
          anchors.fill: parent
          cursorShape: Qt.PointingHandCursor
          onClicked: root.host.toggle("dashboard", "weather")
        }
      }

      // Clock pill with bright inner time badge (click opens Calendar anchored here)
      Rectangle {
        id: clockPill
        anchors.verticalCenter: parent.verticalCenter
        height: root.pillH
        width: cRow.implicitWidth + Tk.px(6)
        radius: height / 2
        color: root.innerBg
        Row {
          id: cRow
          anchors.verticalCenter: parent.verticalCenter
          anchors.right: parent.right
          anchors.rightMargin: Tk.px(3)
          spacing: Tk.px(6)
          MText {
            anchors.verticalCenter: parent.verticalCenter
            leftPadding: Tk.px(6)
            text: Qt.formatDate(clock.date, "ddd, dd/MM")
            font.pointSize: Math.max(8, Tk.label.small)
            color: root.ink
          }
          Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            height: root.pillH - Tk.px(6)
            width: timeLbl.implicitWidth + Tk.px(12)
            radius: height / 2
            color: root.brightBg
            MText {
              id: timeLbl
              anchors.centerIn: parent
              text: Sys.hour(clock.date) + ":" + Qt.formatTime(clock.date, "mm")
              font.pointSize: Math.max(8, Tk.label.small)
              weight: Font.Bold
              color: root.brightInk
            }
          }
        }
        MouseArea {
          anchors.fill: parent
          cursorShape: Qt.PointingHandCursor
          acceptedButtons: Qt.LeftButton | Qt.RightButton
          onClicked: e => root.host.toggle(e.button === Qt.RightButton ? "sidebar" : "dashboard")
        }
      }

      // Bright Audio + Network cluster capsule
      Rectangle {
        id: sysCluster
        anchors.verticalCenter: parent.verticalCenter
        height: root.pillH
        width: sRow.implicitWidth + Tk.px(12)
        radius: height / 2
        color: root.brightBg
        Row {
          id: sRow
          anchors.centerIn: parent
          spacing: Tk.px(5)
          MIcon {
            readonly property var sink: Pipewire.defaultAudioSink
            readonly property bool muted: !sink || !sink.audio || sink.audio.muted
            anchors.verticalCenter: parent.verticalCenter
            text: muted ? "no_sound" : "volume_up"
            size: Math.max(12, Tk.iconSize.small - 1)
            fill: 1
            color: root.brightInk
          }
          MIcon {
            anchors.verticalCenter: parent.verticalCenter
            text: Sys.ethernet ? "cable" : Sys.wifi ? Sys.networkIcon(Sys.strength) : "wifi_off"
            size: Math.max(12, Tk.iconSize.small - 1)
            color: root.brightInk
          }
        }
      }

      // Adjustment button: swap between Glass 3D, Minimap, and iNiR anytime
      Rectangle {
        id: themeBtn
        visible: !!root.ml4wCfg.showTools
        anchors.verticalCenter: parent.verticalCenter
        width: root.pillH
        height: root.pillH
        radius: height / 2
        color: (themeMouse.containsMouse || root.scope.popout === "barThemes") ? root.brightBg : root.innerBg
        MIcon {
          anchors.centerIn: parent
          text: "dashboard_customize"
          size: Math.max(12, Tk.iconSize.small - 1)
          fill: root.scope.popout === "barThemes" ? 1 : 0
          color: (themeMouse.containsMouse || root.scope.popout === "barThemes") ? root.brightInk : root.ink
        }
        MouseArea {
          id: themeMouse
          anchors.fill: parent
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          acceptedButtons: Qt.LeftButton | Qt.MiddleButton
          onEntered: root.host.showTooltip(themeBtn, "Bar style & layout\nLeft: Switch · Middle: Settings")
          onExited: root.host.hideTooltip(themeBtn)
          onClicked: e => {
            root.host.hideTooltip(themeBtn)
            if (e.button === Qt.MiddleButton) root.host.toggle("settings", "taskbar")
            else if (root.scope.popout === "barThemes") root.scope.popout = ""
            else root.scope.openPopoutKeys("barThemes")
          }
        }
      }

      // Power button
      Rectangle {
        visible: root.cfg.power
        anchors.verticalCenter: parent.verticalCenter
        width: root.pillH - Tk.px(2)
        height: width
        radius: height / 2
        color: pwrMouse.containsMouse ? Qt.alpha(Colours.m3error, 0.22) : "transparent"
        MIcon {
          anchors.centerIn: parent
          text: "power_settings_new"
          size: Math.max(12, Tk.iconSize.small - 1)
          color: Colours.m3error
          weight: 700
        }
        MouseArea {
          id: pwrMouse
          anchors.fill: parent
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onClicked: root.host.toggle("session")
        }
      }
    }
  }
}
