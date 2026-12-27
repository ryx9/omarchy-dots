import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Services.Pipewire
import "../.."

// Hero Dynamic-Island / Concave Notch top bar inspired by github.com/snowarch/iNiR.
// Features:
//   - Slim top bezel frame strip with smooth concave inverse corner fillets
//   - Center obsidian notch housing a crisp monochrome icon toolbar
//   - Smoothly expands downward to show a rich Media Player card (art fade,
//     waveform, scrubbable progress bar, shuffle/prev/play/next/repeat)
//     or Workspaces quick switcher
//   - Flanking circular corner pills: mini album-art ring (left) & tune button (right)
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
  readonly property var player: Sys.player
  readonly property bool hasMedia: !!player && !!(player.trackTitle || player.isPlaying)
  readonly property bool groupsExpanded: false

  // Which expandable notch drawer is open: "" | "media" | "workspaces"
  property string expandedTab: ""
  readonly property bool notchExpanded: expandedTab !== ""

  // Geometry
  readonly property real topStripH: Tk.px(4)
  readonly property real filletR: Tk.px(18)
  readonly property real botR: Tk.px(16)
  readonly property real barRowH: Tk.px(34)
  readonly property real notchW: expandedTab === "media" ? Tk.px(406) : Math.max(Tk.px(360), iconRow.implicitWidth + Tk.px(28))
  readonly property real expandedBodyH: expandedTab === "media" ? Tk.px(158) : (expandedTab === "workspaces" ? Tk.px(66) : 0)
  property real animBodyH: expandedBodyH
  Behavior on animBodyH { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }
  property real animNotchW: notchW
  Behavior on animNotchW { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }

  readonly property real notchTotalH: topStripH + barRowH + animBodyH
  readonly property real notchX: Math.round((width - animNotchW) / 2)
  // Exposed for ScreenScope.qml input mask so clicks inside the expanded notch work.
  readonly property rect notchMaskRect: Qt.rect(notchX - filletR, 0, animNotchW + filletR * 2, notchTotalH)

  implicitHeight: Tk.ml4wBarInner

  // Dark obsidian notch palette (adapts cleanly to light/dark themes)
  readonly property color notchBg: Colours.light
    ? Colours.mix(Colours.palette.m3onSurface, Qt.rgba(0.05, 0.06, 0.09, 1.0), 0.72)
    : Colours.mix(Colours.palette.m3surfaceContainerLowest, Qt.rgba(0.04, 0.05, 0.08, 1.0), 0.55)
  readonly property color notchRim: Qt.alpha(Colours.mix(Colours.m3primary, Qt.rgba(1, 1, 1, 1), 0.30), 0.16)
  readonly property color ink: "#e8ecf4"
  readonly property color subInk: Qt.rgba(0.91, 0.93, 0.96, 0.58)
  readonly property color surfaceSoft: Qt.rgba(1, 1, 1, 0.08)
  readonly property color surfaceActive: Qt.rgba(1, 1, 1, 0.16)
  readonly property color accent: Colours.light ? Colours.mix(Colours.m3primary, Qt.rgba(1, 1, 1, 1), 0.35) : Colours.m3primary
  readonly property color accentPink: Colours.mix(Colours.m3tertiary, Qt.rgba(1, 0.65, 0.75, 1), 0.35)

  // Live media progress timer while expanded
  property real posFrac: player && player.length > 0 ? Math.max(0, Math.min(1, player.position / player.length)) : 0
  Timer {
    running: root.expandedTab === "media" && root.player && root.player.isPlaying
    interval: 500
    repeat: true
    triggeredOnStart: true
    onTriggered: {
      if (root.player && root.player.length > 0) {
        root.player.positionChanged()
        root.posFrac = Math.max(0, Math.min(1, root.player.position / root.player.length))
      }
    }
  }
  function fmtSec(sec) {
    const s = Math.max(0, Math.floor(sec || 0))
    const m = Math.floor(s / 60)
    const r = s % 60
    return m + ":" + (r < 10 ? "0" : "") + r
  }

  // Host contract for ScreenScope.qml
  function centreOf(item) {
    if (!item) return width / 2
    return Math.round(item.mapToItem(root, item.width / 2, 0).x)
  }
  readonly property real dashAnchorX: Math.round(width / 2)
  function clockCenterX() { return dashAnchorX }
  function statusPopouts() { return ["barThemes", "audio", "network", "bluetooth", "battery"] }
  function popoutCenterFor(name) {
    if (name === "barThemes") return centreOf(rightTuneBtn)
    return width / 2
  }
  function popoutAt(x) { return null }
  function hoverAt(x, onBar) {}
  function handleWheel(x, dy) {
    if (x >= notchX && x <= notchX + animNotchW) {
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

  function toggleTab(name) {
    expandedTab = (expandedTab === name) ? "" : name
  }

  function wsObject(id) {
    const v = Hyprland.workspaces ? Hyprland.workspaces.values : []
    for (let i = 0; i < v.length; i++) if (v[i].id === id) return v[i]
    return null
  }

  Connections {
    target: Hyprland
    function onRawEvent(e) {
      const n = e.name
      if (n.endsWith("v2")) return
      if (["workspace", "openwindow", "closewindow", "movewindow"].indexOf(n) >= 0) {
        Hyprland.refreshWorkspaces()
        Hyprland.refreshToplevels()
      }
    }
  }
  Component.onCompleted: {
    Hyprland.refreshWorkspaces()
    Hyprland.refreshToplevels()
  }

  // ── Thin top bezel strip spanning full screen width (matching iNiR hero)
  Rectangle {
    x: 0; y: 0
    width: root.width
    height: root.topStripH
    color: root.notchBg
  }

  // ── Flanking top-left mini circular album-art / launcher button
  Rectangle {
    id: leftArtBtn
    x: Math.max(Tk.px(10), root.notchX - root.filletR - width - Tk.px(10))
    y: root.topStripH + Tk.px(5)
    width: Tk.px(26)
    height: width
    radius: width / 2
    color: root.notchBg
    border.width: 1.5
    border.color: root.hasMedia ? root.accentPink : root.notchRim
    clip: true

    Image {
      id: cornerArt
      anchors.fill: parent
      anchors.margins: 2
      visible: root.player && root.player.trackArtUrl && status === Image.Ready
      source: root.player && root.player.trackArtUrl ? String(root.player.trackArtUrl) : ""
      fillMode: Image.PreserveAspectCrop
      smooth: true
      layer.enabled: visible
      layer.effect: ShaderMaskEffect { maskItem: cornerArtMask }
    }
    Rectangle { id: cornerArtMask; anchors.fill: parent; anchors.margins: 2; radius: width / 2; visible: false }

    LogoIcon {
      anchors.centerIn: parent
      visible: !cornerArt.visible
      width: Tk.px(14)
      height: width
      value: root.cfg.logoIcon
      size: width
      colour: root.ink
    }
    MouseArea {
      anchors.fill: parent
      cursorShape: Qt.PointingHandCursor
      acceptedButtons: Qt.LeftButton | Qt.RightButton
      onClicked: e => {
        if (e.button === Qt.RightButton) root.host.toggle("launcher")
        else root.toggleTab("media")
      }
    }
  }

  // ── Flanking top-right mini circular tune/adjustment button
  Rectangle {
    id: rightTuneBtn
    x: Math.min(root.width - width - Tk.px(10), root.notchX + root.animNotchW + root.filletR + Tk.px(10))
    y: root.topStripH + Tk.px(5)
    width: Tk.px(26)
    height: width
    radius: width / 2
    color: root.scope.popout === "barThemes" ? root.surfaceActive : root.notchBg
    border.width: 1.5
    border.color: root.scope.popout === "barThemes" ? root.accent : root.notchRim

    MIcon {
      anchors.centerIn: parent
      text: "tune"
      size: Tk.px(14)
      color: root.scope.popout === "barThemes" ? root.accent : root.ink
    }
    MouseArea {
      anchors.fill: parent
      hoverEnabled: true
      cursorShape: Qt.PointingHandCursor
      acceptedButtons: Qt.LeftButton | Qt.MiddleButton
      onEntered: root.host.showTooltip(rightTuneBtn, "Bar style & layout\nSwitch: Glass 3D / Minimap / iNiR")
      onExited: root.host.hideTooltip(rightTuneBtn)
      onClicked: e => {
        root.host.hideTooltip(rightTuneBtn)
        if (e.button === Qt.MiddleButton) root.host.toggle("settings", "taskbar")
        else if (root.scope.popout === "barThemes") root.scope.popout = ""
        else root.scope.openPopoutKeys("barThemes")
      }
    }
  }

  // ── CENTER CONCAVE-FILLET OBSIDIAN NOTCH
  Canvas {
    id: notchShape
    x: root.notchX - root.filletR
    y: 0
    width: root.animNotchW + root.filletR * 2
    height: root.notchTotalH
    antialiasing: true

    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()
    Connections {
      target: root
      function onNotchBgChanged() { notchShape.requestPaint() }
    }

    onPaint: {
      const ctx = getContext("2d")
      ctx.reset()
      const w = width
      const h = height
      const fr = root.filletR
      const br = Math.min(root.botR, (h - root.topStripH) * 0.5)
      const topY = root.topStripH

      ctx.beginPath()
      ctx.moveTo(0, 0)
      ctx.lineTo(w, 0)
      ctx.lineTo(w, topY)
      // Right concave inverse curve flaring into top bezel
      ctx.quadraticCurveTo(w - fr, topY, w - fr, topY + fr)
      // Right vertical edge down to bottom-right radius
      ctx.lineTo(w - fr, h - br)
      ctx.quadraticCurveTo(w - fr, h, w - fr - br, h)
      // Bottom flat edge
      ctx.lineTo(fr + br, h)
      ctx.quadraticCurveTo(fr, h, fr, h - br)
      // Left vertical edge up to concave inverse curve
      ctx.lineTo(fr, topY + fr)
      ctx.quadraticCurveTo(fr, topY, 0, topY)
      ctx.closePath()
      ctx.fillStyle = root.notchBg.toString()
      ctx.fill()
    }
  }

  // ── NOTCH CONTENTS (icon toolbar + expandable card)
  Item {
    id: notchInner
    x: root.notchX
    y: root.topStripH
    width: root.animNotchW
    height: root.barRowH + root.animBodyH
    clip: true

    // Top monochrome icon toolbar (exact iNiR hero row)
    Row {
      id: iconRow
      anchors.horizontalCenter: parent.horizontalCenter
      y: Math.round((root.barRowH - height) / 2)
      spacing: Tk.px(6)

      NotchIcon { icon: "music_note"; active: root.expandedTab === "media"; tip: "Media player"; onClicked: root.toggleTab("media") }
      NotchIcon { icon: "view_quilt"; active: root.expandedTab === "workspaces"; tip: "Workspaces (" + root.activeWsId + ")"; onClicked: root.toggleTab("workspaces") }
      NotchIcon { icon: "apps"; tip: "Launcher"; onClicked: root.host.toggle("launcher") }
      NotchIcon { icon: "bedtime"; active: IdleService.enabled; tip: "Keep awake"; onClicked: IdleService.toggle() }
      NotchIcon { icon: "calendar_month"; tip: "Calendar & Dashboard"; onClicked: root.host.toggle("dashboard") }
      NotchIcon { icon: "monitoring"; tip: "Performance"; onClicked: root.host.toggle("dashboard", "performance") }
      NotchIcon { icon: "grid_view"; tip: "Overview"; onClicked: root.host.toggle("overview") }
      NotchIcon { icon: "timer"; tip: "Utilities"; onClicked: root.host.toggle("utilities") }

      Rectangle {
        width: 1
        height: Tk.px(14)
        anchors.verticalCenter: parent.verticalCenter
        color: Qt.rgba(1, 1, 1, 0.16)
      }

      NotchIcon { icon: NotifService.count > 0 ? "notifications_unread" : "notifications"; active: NotifService.count > 0; tip: "Notifications"; onClicked: root.host.toggle("sidebar") }
      NotchIcon { icon: "tune"; active: root.scope.popout === "barThemes"; tip: "Bar style & layout"; onClicked: {
        if (root.scope.popout === "barThemes") root.scope.popout = ""
        else root.scope.openPopoutKeys("barThemes")
      } }
      NotchIcon { icon: "settings"; tip: "Settings"; onClicked: root.host.toggle("settings") }
      NotchIcon { icon: "power_settings_new"; tip: "Power menu"; onClicked: root.host.toggle("session") }
    }

    // ── Expanded Media Player Card (mirrors iNiR hero media notch!)
    Item {
      id: mediaCard
      visible: opacity > 0.02
      opacity: root.expandedTab === "media" ? 1 : 0
      Behavior on opacity { NumberAnimation { duration: 160 } }
      x: Tk.px(18)
      y: root.barRowH + Tk.px(6)
      width: root.animNotchW - Tk.px(36)
      height: Tk.px(144)

      Row {
        id: mediaTop
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        spacing: Tk.px(16)
        height: Tk.px(82)

        // Album art with right-side fade into obsidian notch background
        Item {
          width: Tk.px(86)
          height: Tk.px(82)
          clip: true
          Rectangle {
            id: artBox
            anchors.fill: parent
            radius: Tk.px(10)
            color: root.surfaceSoft
            clip: true
            Image {
              id: bigArt
              anchors.fill: parent
              visible: root.player && root.player.trackArtUrl && status === Image.Ready
              source: root.player && root.player.trackArtUrl ? String(root.player.trackArtUrl) : ""
              fillMode: Image.PreserveAspectCrop
              smooth: true
            }
            MIcon {
              anchors.centerIn: parent
              visible: !bigArt.visible
              text: "music_note"
              size: Tk.px(28)
              color: root.subInk
            }
            // Right-edge fade gradient into notch background (signature iNiR look)
            Rectangle {
              anchors.top: parent.top
              anchors.bottom: parent.bottom
              anchors.right: parent.right
              width: parent.width * 0.45
              gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0.0; color: "transparent" }
                GradientStop { position: 1.0; color: root.notchBg }
              }
            }
          }
        }

        // Track title, artist, mini animated waveform
        Column {
          anchors.verticalCenter: parent.verticalCenter
          spacing: Tk.px(3)
          width: mediaTop.width - Tk.px(120)

          MText {
            width: parent.width
            text: root.player ? (root.player.trackTitle || "Nothing playing") : "No active media"
            font.pointSize: Tk.title.small
            weight: Font.Bold
            color: root.ink
            elide: Text.ElideRight
          }
          MText {
            width: parent.width
            text: root.player ? (root.player.trackArtist || "Unknown artist") : "Play audio to control here"
            font.pointSize: Tk.label.large
            color: root.subInk
            elide: Text.ElideRight
          }
          // Subtle animated waveform bars
          Row {
            spacing: Tk.px(2)
            height: Tk.px(12)
            anchors.topMargin: Tk.px(2)
            Repeater {
              model: [0.35, 0.85, 0.55, 1.0, 0.65, 0.40]
              delegate: Rectangle {
                required property real modelData
                width: Tk.px(2)
                height: Tk.px(root.player && root.player.isPlaying ? Math.round(4 + modelData * 8) : 3)
                radius: 1
                anchors.verticalCenter: parent.verticalCenter
                color: root.accentPink
                Behavior on height { NumberAnimation { duration: 220 } }
              }
            }
          }
        }
      }

      // Progress scrub bar (elapsed — track/thumb — -remaining)
      RowLayout {
        id: progRow
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: mediaTop.bottom
        anchors.topMargin: Tk.px(10)
        spacing: Tk.px(8)

        MText {
          text: root.player ? root.fmtSec(root.player.position) : "0:00"
          font.family: Tk.mono
          font.pointSize: Math.max(8, Tk.label.small - 1)
          color: root.subInk
        }

        Item {
          Layout.fillWidth: true
          height: Tk.px(14)

          Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            anchors.left: parent.left
            anchors.right: parent.right
            height: Tk.px(3)
            radius: height / 2
            color: Qt.rgba(1, 1, 1, 0.14)
          }
          Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            anchors.left: parent.left
            width: parent.width * root.posFrac
            height: Tk.px(3)
            radius: height / 2
            color: root.ink
          }
          Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            x: Math.max(0, Math.min(parent.width - width, parent.width * root.posFrac - width / 2))
            width: Tk.px(10)
            height: width
            radius: width / 2
            color: root.ink
          }
          MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: e => {
              if (root.player && root.player.canSeek && root.player.length > 0) {
                const frac = Math.max(0, Math.min(1, e.x / width))
                root.player.position = frac * root.player.length
                root.posFrac = frac
              }
            }
          }
        }

        MText {
          text: root.player && root.player.length > 0 ? "-" + root.fmtSec(root.player.length - root.player.position) : "-0:00"
          font.family: Tk.mono
          font.pointSize: Math.max(8, Tk.label.small - 1)
          color: root.subInk
        }
      }

      // Centered transport controls (prev / large circular play-pause / next)
      Row {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        spacing: Tk.px(14)

        TransportBtn { icon: "skip_previous"; size: Tk.px(28); enabled: !!(root.player && root.player.canGoPrevious); onClicked: root.player.previous() }
        Rectangle {
          width: Tk.px(34)
          height: width
          radius: width / 2
          color: playArea.containsMouse ? Qt.rgba(1, 1, 1, 0.24) : root.surfaceActive
          MIcon {
            anchors.centerIn: parent
            text: root.player && root.player.isPlaying ? "pause" : "play_arrow"
            size: Tk.px(18)
            fill: 1
            color: root.ink
          }
          MouseArea {
            id: playArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: if (root.player && root.player.canTogglePlaying) root.player.togglePlaying()
          }
        }
        TransportBtn { icon: "skip_next"; size: Tk.px(28); enabled: !!(root.player && root.player.canGoNext); onClicked: root.player.next() }
      }
    }

    // ── Expanded Workspaces Quick Switcher Card
    Row {
      visible: root.expandedTab === "workspaces"
      anchors.horizontalCenter: parent.horizontalCenter
      y: root.barRowH + Tk.px(12)
      spacing: Tk.px(8)

      Repeater {
        model: 8
        delegate: Rectangle {
          required property int index
          readonly property int wsId: index + 1
          readonly property var obj: root.wsObject(wsId)
          readonly property bool occ: obj && obj.toplevels && obj.toplevels.values.length > 0
          readonly property bool act: wsId === root.activeWsId
          width: Tk.px(34)
          height: Tk.px(34)
          radius: Tk.px(10)
          color: act ? root.surfaceActive : (occ ? root.surfaceSoft : "transparent")
          border.width: 1
          border.color: act ? root.accent : (occ ? Qt.rgba(1, 1, 1, 0.14) : Qt.rgba(1, 1, 1, 0.06))
          MText {
            anchors.centerIn: parent
            text: String(wsId)
            font.pointSize: Tk.label.large
            weight: act ? Font.Bold : Font.Medium
            color: act ? root.ink : (occ ? root.subInk : Qt.rgba(1, 1, 1, 0.28))
          }
          MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: { Sys.workspace(wsId); root.expandedTab = "" }
          }
        }
      }
    }
  }

  component NotchIcon: Rectangle {
    id: ni
    property string icon: ""
    property bool active: false
    property string tip: ""
    signal clicked()

    width: Tk.px(24)
    height: width
    radius: width / 2
    color: ni.active ? root.surfaceActive : (niMouse.containsMouse ? root.surfaceSoft : "transparent")
    Behavior on color { CAnim {} }

    MIcon {
      anchors.centerIn: parent
      text: ni.icon
      size: Tk.px(14)
      fill: ni.active ? 1 : 0
      color: ni.active ? root.ink : root.subInk
    }
    MouseArea {
      id: niMouse
      anchors.fill: parent
      hoverEnabled: true
      cursorShape: Qt.PointingHandCursor
      onEntered: if (ni.tip) root.host.showTooltip(ni, ni.tip)
      onExited: root.host.hideTooltip(ni)
      onClicked: ni.clicked()
    }
  }

  component TransportBtn: Rectangle {
    id: tb
    property string icon: ""
    property int size: Tk.px(28)
    signal clicked()

    width: size
    height: size
    radius: size / 2
    color: tbMouse.containsMouse ? root.surfaceActive : root.surfaceSoft
    opacity: enabled ? 1.0 : 0.45

    MIcon {
      anchors.centerIn: parent
      text: tb.icon
      size: Tk.px(16)
      color: root.ink
    }
    MouseArea {
      id: tbMouse
      anchors.fill: parent
      hoverEnabled: true
      enabled: tb.enabled
      cursorShape: Qt.PointingHandCursor
      onClicked: tb.clicked()
    }
  }
}
