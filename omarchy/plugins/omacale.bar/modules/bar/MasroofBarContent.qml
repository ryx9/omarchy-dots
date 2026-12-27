import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Services.UPower
import Quickshell.Services.Pipewire
import Quickshell.Bluetooth
import "../.."

// Minimal flat matte top bar inspired by github.com/masroof-maindak/.dotfiles.
// Features:
//   - Full-width theme-native matte bar with 1px bottom border hairline
//   - Left: rounded-square art/app badge + stacked two-line app class & title
//   - Center: colored workspace squircle tiles + live proportional Hyprland minimap
//   - Right: battery, volume, quick status icons, adjustment (style/layout) button,
//            vertical divider, and stacked two-line clock (click -> Calendar)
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
  readonly property bool groupsExpanded: false

  implicitHeight: Tk.ml4wBarInner

  // ── Theme-native matte palette (follows both dark & light Omarchy themes)
  function pal(keys, fallback) {
    const raw = Colours.themeRaw || {}
    for (let i = 0; i < keys.length; i++) {
      if (raw[keys[i]]) return Colours.hex(raw[keys[i]])
    }
    return fallback
  }

  readonly property color barBg: Colours.palette.m3surface
  readonly property color barBorder: Colours.mix(barBg, Colours.m3onSurface, Colours.light ? 0.14 : 0.16)
  readonly property color ink: Colours.m3onSurface
  readonly property color inkSecondary: Colours.mix(barBg, Colours.m3onSurface, 0.62)
  readonly property color inkDim: Colours.mix(barBg, Colours.m3onSurface, 0.34)
  readonly property color accent: pal(["yellow", "accent", "color3"], Colours.m3primary)
  readonly property color greenCol: pal(["green", "color2"], Colours.m3secondary)
  readonly property color redCol: pal(["red", "color1"], Colours.m3error)
  readonly property color blueCol: pal(["blue", "cyan", "color4"], Colours.m3primary)
  readonly property color magentaCol: pal(["magenta", "color5"], Colours.m3tertiary)
  readonly property color orangeCol: pal(["orange", "bright_red", "color6"], accent)
  readonly property var wsColors: [redCol, accent, greenCol, blueCol, magentaCol, orangeCol]

  readonly property color minimapBg: Colours.mix(barBg, Colours.m3onSurface, Colours.light ? 0.07 : 0.08)
  readonly property color minimapWin: Colours.mix(barBg, Colours.m3onSurface, Colours.light ? 0.18 : 0.22)
  readonly property color minimapWinFocused: Colours.mix(barBg, Colours.m3onSurface, Colours.light ? 0.34 : 0.38)

  // ── Live Hyprland window / workspace snapshot
  property int hyprRev: 0
  Connections {
    target: Hyprland
    function onRawEvent(e) {
      const n = e.name
      if (n.endsWith("v2")) return
      if (["workspace", "moveworkspace", "activespecial", "focusedmon",
           "openwindow", "closewindow", "movewindow", "windowtitle",
           "activewindow", "changefloatingmode", "fullscreen"].indexOf(n) >= 0) {
        Hyprland.refreshWorkspaces()
        Hyprland.refreshToplevels()
        Hyprland.refreshMonitors()
        revTimer.restart()
      }
    }
  }
  Timer {
    id: revTimer
    interval: 40
    onTriggered: root.hyprRev++
  }
  Component.onCompleted: {
    Hyprland.refreshWorkspaces()
    Hyprland.refreshToplevels()
    Hyprland.refreshMonitors()
  }

  readonly property var wsSnapshot: {
    void(hyprRev)
    const active = root.activeWsId
    const monW = Math.max(1, root.monitor && root.monitor.width ? root.monitor.width / (root.monitor.scale || 1) : root.screen.width)
    const monH = Math.max(1, root.monitor && root.monitor.height ? root.monitor.height / (root.monitor.scale || 1) : root.screen.height)
    const counts = {}
    const urgent = {}
    const activeWins = []
    const tops = Hyprland.toplevels ? Hyprland.toplevels.values : []
    for (let i = 0; i < tops.length; i++) {
      const tl = tops[i]
      const ipc = tl && tl.lastIpcObject ? tl.lastIpcObject : null
      if (!ipc || !ipc.workspace) continue
      const wsId = ipc.workspace.id
      if (!(wsId > 0)) continue
      counts[wsId] = (counts[wsId] || 0) + 1
      if (wsId === active && !ipc.floating && ipc.size && ipc.at && ipc.size[0] > 0 && ipc.size[1] > 0) {
        activeWins.push({
          addr: String(ipc.address || ""),
          x: ipc.at[0],
          y: ipc.at[1],
          w: ipc.size[0],
          h: ipc.size[1],
          title: String(ipc.title || ipc.class || ""),
          focused: ipc.focusHistoryID === 0
        })
      }
    }

    const wsList = []
    const seen = {}
    const wsValues = Hyprland.workspaces ? Hyprland.workspaces.values : []
    for (let i = 0; i < wsValues.length; i++) {
      const w = wsValues[i]
      if (!w || !(w.id > 0)) continue
      seen[w.id] = true
      const c = counts[w.id] || 0
      if (w.id === active || c > 0) wsList.push({ id: w.id, count: c, isUrgent: !!urgent[w.id] })
    }
    if (!seen[active]) wsList.push({ id: active, count: counts[active] || 0, isUrgent: false })
    wsList.sort((a, b) => a.id - b.id)

    const left = []
    const right = []
    for (let i = 0; i < wsList.length; i++) {
      const item = wsList[i]
      if (item.id < active) left.push(item)
      else if (item.id > active) right.push(item)
    }

    // Build scaled proportional minimap rects for active workspace tiled windows
    let minX = monW, minY = monH, maxX = 0, maxY = 0
    for (let i = 0; i < activeWins.length; i++) {
      const r = activeWins[i]
      minX = Math.min(minX, r.x)
      minY = Math.min(minY, r.y)
      maxX = Math.max(maxX, r.x + r.w)
      maxY = Math.max(maxY, r.y + r.h)
    }
    const mapH = Math.max(16, root.height - Tk.px(16))
    const spanW = Math.max(1, maxX - minX)
    const spanH = Math.max(1, maxY - minY)
    const maxMapW = Math.min(Tk.px(220), Math.max(Tk.px(80), root.width * 0.22))
    const scale = Math.min(mapH / Math.max(spanH, monH * 0.5), maxMapW / spanW)
    const mapRects = activeWins.map(r => ({
      addr: r.addr,
      x: (r.x - minX) * scale,
      y: (r.y - minY) * scale,
      w: Math.max(3, r.w * scale - 2),
      h: Math.max(3, r.h * scale - 2),
      title: r.title,
      focused: r.focused
    }))
    const mapW = activeWins.length > 0 ? Math.max(Tk.px(28), Math.round(spanW * scale)) : 0
    const mapRealH = activeWins.length > 0 ? Math.max(mapH, Math.round(spanH * scale)) : 0

    return {
      left: left,
      right: right,
      activeCount: counts[active] || 0,
      mapRects: mapRects,
      mapW: mapW,
      mapH: Math.min(mapH, mapRealH)
    }
  }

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
    void(clockChip.x); void(clockChip.width)
    return clockChip && clockChip.visible ? Math.round(clockChip.mapToItem(root, clockChip.width / 2, 0).x) : -1
  }
  function clockCenterX() { return dashAnchorX }
  function statusPopouts() {
    const out = []
    for (let i = 0; i < rightStatusRow.children.length; i++) {
      const c = rightStatusRow.children[i]
      if (c.visible && c.popout && out.indexOf(c.popout) < 0) out.push(c.popout)
    }
    return out
  }
  function popoutCenterFor(name) {
    if (name === "barThemes" && themeChip.visible) return centreOf(themeChip)
    if (name === "activewindow" && leftInfo.visible) return centreOf(leftInfo)
    for (let i = 0; i < rightStatusRow.children.length; i++) {
      const c = rightStatusRow.children[i]
      if (c.visible && c.popout === name) return centreOf(c)
    }
    return width / 2
  }
  function popoutAt(x) {
    for (let i = 0; i < rightStatusRow.children.length; i++) {
      const c = rightStatusRow.children[i]
      if (!c.visible || !c.popout) continue
      if (hitX(c, x)) return { name: c.popout, center: centreOf(c) }
    }
    if (cfg.popouts.activeWindow && Sys.activeToplevel && hitX(leftInfo, x))
      return { name: "activewindow", center: centreOf(leftInfo) }
    return null
  }
  function hoverAt(x, onBar) {}
  function handleWheel(x, dy) {
    if (hitX(wsCenter, x)) {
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

  SystemClock { id: clock; precision: SystemClock.Minutes }
  PwObjectTracker { objects: [Pipewire.defaultAudioSink, Pipewire.defaultAudioSource] }

  // ── Full-width matte strip + 1px bottom hairline border
  Rectangle {
    anchors.fill: parent
    color: root.barBg

    Rectangle {
      anchors.left: parent.left
      anchors.right: parent.right
      anchors.bottom: parent.bottom
      height: 1
      color: root.barBorder
    }
  }

  // ── LEFT: Media/App badge + two-line stacked active window title
  Row {
    id: leftInfo
    anchors.left: parent.left
    anchors.leftMargin: Tk.px(8)
    anchors.verticalCenter: parent.verticalCenter
    spacing: Tk.px(10)

    readonly property var tl: Sys.activeToplevel
    readonly property string appId: tl && tl.wayland && tl.wayland.appId ? String(tl.wayland.appId) : "desktop"
    readonly property string winTitle: tl && tl.title ? String(tl.title) : "Desktop"
    readonly property string artUrl: Sys.player && Sys.player.trackArtUrl ? String(Sys.player.trackArtUrl) : ""

    Rectangle {
      width: Math.max(24, root.height - Tk.px(10))
      height: width
      radius: Tk.px(4)
      color: root.minimapBg
      border.width: 1
      border.color: root.barBorder
      clip: true
      anchors.verticalCenter: parent.verticalCenter

      Image {
        id: mediaArt
        anchors.fill: parent
        visible: leftInfo.artUrl !== "" && status === Image.Ready
        source: leftInfo.artUrl
        fillMode: Image.PreserveAspectCrop
        smooth: true
      }
      LogoIcon {
        anchors.centerIn: parent
        visible: !mediaArt.visible
        width: Math.round(parent.width * 0.62)
        height: width
        value: root.cfg.logoIcon
        size: width
        colour: root.ink
      }
      MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: e => root.host.toggle(e.button === Qt.RightButton ? "settings" : "launcher")
      }
    }

    Column {
      anchors.verticalCenter: parent.verticalCenter
      spacing: -1
      width: Math.min(Tk.px(250), Math.max(Tk.px(60), root.width * 0.24))

      MText {
        width: parent.width
        text: leftInfo.appId
        font.pointSize: Math.max(8, Tk.label.small)
        color: root.inkSecondary
        elide: Text.ElideRight
      }
      MText {
        width: parent.width
        text: leftInfo.winTitle
        font.pointSize: Tk.label.large
        weight: Font.Bold
        color: root.ink
        elide: Text.ElideRight
      }
      MouseArea {
        anchors.fill: parent
        visible: false
      }
    }
  }

  // ── CENTER: Colored workspace squircle tiles + live proportional minimap
  Row {
    id: wsCenter
    anchors.centerIn: parent
    spacing: Tk.px(6)
    height: root.height

    Repeater {
      model: root.wsSnapshot.left
      delegate: WsTile {
        required property var modelData
        anchors.verticalCenter: parent.verticalCenter
        wsId: modelData.id
        winCount: modelData.count
        isUrgent: modelData.isUrgent
      }
    }

    // Center live minimap of active workspace tiled windows
    Item {
      id: minimapWrap
      anchors.verticalCenter: parent.verticalCenter
      readonly property bool hasMap: root.wsSnapshot.mapRects.length > 0
      width: hasMap ? root.wsSnapshot.mapW + Tk.px(10) : emptyTile.width
      height: hasMap ? root.wsSnapshot.mapH + Tk.px(8) : emptyTile.height

      Rectangle {
        visible: minimapWrap.hasMap
        anchors.fill: parent
        radius: Tk.px(4)
        color: root.minimapBg
        border.width: 1
        border.color: root.barBorder

        Item {
          anchors.fill: parent
          anchors.leftMargin: Tk.px(5)
          anchors.rightMargin: Tk.px(5)
          anchors.topMargin: Tk.px(4)
          anchors.bottomMargin: Tk.px(4)

          Repeater {
            model: root.wsSnapshot.mapRects
            delegate: Rectangle {
              required property var modelData
              x: modelData.x
              y: modelData.y
              width: modelData.w
              height: modelData.h
              radius: Math.max(1, Math.min(2, Math.round(height / 4)))
              color: modelData.focused ? root.minimapWinFocused : root.minimapWin
              opacity: modelData.focused ? 1.0 : 0.85
              MouseArea {
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                  if (modelData.addr)
                    Quickshell.execDetached(["hyprctl", "dispatch", "focuswindow", "address:" + modelData.addr])
                }
                onEntered: if (modelData.title) root.host.showTooltip(parent, modelData.title)
                onExited: root.host.hideTooltip(parent)
              }
            }
          }
        }
      }

      WsTile {
        id: emptyTile
        visible: !minimapWrap.hasMap
        anchors.centerIn: parent
        wsId: root.activeWsId
        winCount: 0
        isFocused: true
      }
    }

    Repeater {
      model: root.wsSnapshot.right
      delegate: WsTile {
        required property var modelData
        anchors.verticalCenter: parent.verticalCenter
        wsId: modelData.id
        winCount: modelData.count
        isUrgent: modelData.isUrgent
      }
    }
  }

  component WsTile: Item {
    id: tile
    property int wsId: 1
    property int winCount: 0
    property bool isUrgent: false
    property bool isFocused: false

    readonly property int tileH: Math.max(18, root.height - Tk.px(16))
    readonly property int cellSize: Math.max(8, Math.round(tileH * 0.50))
    readonly property int slotGap: Tk.px(3)
    readonly property int cols: Math.max(1, winCount)
    readonly property real gridW: cols * cellSize + slotGap * (cols - 1)
    readonly property real pad: (tileH - cellSize) / 2
    readonly property color tileCol: isUrgent ? root.redCol : root.wsColors[(Math.max(1, wsId) - 1) % root.wsColors.length]

    width: winCount > 0 ? Math.max(tileH, Math.round(gridW + pad * 2)) : tileH
    height: tileH

    // Colored window squircles (one rounded square per window)
    Row {
      anchors.centerIn: parent
      spacing: tile.slotGap
      visible: tile.winCount > 0
      Repeater {
        model: tile.winCount
        delegate: Rectangle {
          width: tile.cellSize
          height: tile.cellSize
          radius: Math.max(2, Math.round(width * 0.22))
          color: tile.tileCol
        }
      }
    }

    // Hollow squircle when active workspace is empty
    Rectangle {
      visible: tile.winCount === 0
      anchors.centerIn: parent
      width: Math.round(tile.tileH * 0.62)
      height: width
      radius: Tk.px(3)
      color: "transparent"
      border.width: 1.5
      border.color: tile.isFocused ? root.accent : root.inkDim
    }

    MouseArea {
      anchors.fill: parent
      hoverEnabled: true
      cursorShape: Qt.PointingHandCursor
      onClicked: Sys.workspace(tile.wsId)
      onEntered: root.host.showTooltip(tile, "Workspace " + tile.wsId + " · " + tile.winCount + (tile.winCount === 1 ? " window" : " windows"))
      onExited: root.host.hideTooltip(tile)
    }
  }

  // ── RIGHT: Battery, Volume, adjustment button, divider, two-line Clock
  Row {
    id: rightArea
    anchors.right: parent.right
    anchors.rightMargin: Tk.px(14)
    anchors.verticalCenter: parent.verticalCenter
    spacing: Tk.px(14)

    Row {
      id: rightStatusRow
      anchors.verticalCenter: parent.verticalCenter
      spacing: Tk.px(14)

      // Battery indicator
      Row {
        readonly property string popout: "battery"
        readonly property var dev: UPower.displayDevice
        readonly property bool laptop: dev && dev.isLaptopBattery
        readonly property bool charging: dev && [UPowerDeviceState.Charging, UPowerDeviceState.FullyCharged, UPowerDeviceState.PendingCharge].indexOf(dev.state) >= 0
        readonly property int pct: dev ? Math.round(dev.percentage * 100) : 0
        readonly property color bCol: !laptop ? root.ink
          : (pct <= 20 && !charging ? root.redCol : (charging ? root.greenCol : root.ink))
        visible: root.cfg.status.battery && laptop
        anchors.verticalCenter: parent.verticalCenter
        spacing: Tk.px(4)
        MIcon {
          anchors.verticalCenter: parent.verticalCenter
          text: Sys.batteryIcon(parent.dev.percentage, parent.charging)
          size: Tk.iconSize.medium
          fill: 1
          color: parent.bCol
        }
        MText {
          anchors.verticalCenter: parent.verticalCenter
          text: String(parent.pct)
          font.pointSize: Tk.label.large
          weight: Font.Bold
          color: parent.bCol
        }
      }

      // Volume indicator
      Row {
        readonly property string popout: "audio"
        readonly property var sink: Pipewire.defaultAudioSink
        readonly property real vol: sink && sink.audio ? sink.audio.volume : 0
        readonly property bool muted: !sink || !sink.audio || sink.audio.muted
        visible: root.cfg.status.audio
        anchors.verticalCenter: parent.verticalCenter
        spacing: Tk.px(4)
        MIcon {
          anchors.verticalCenter: parent.verticalCenter
          text: parent.muted ? "no_sound" : parent.vol >= 0.5 ? "volume_up" : parent.vol > 0 ? "volume_down" : "volume_mute"
          size: Tk.iconSize.medium
          fill: 1
          color: parent.muted ? root.inkDim : root.ink
        }
        MText {
          anchors.verticalCenter: parent.verticalCenter
          text: String(Math.round(parent.vol * 100))
          font.pointSize: Tk.label.large
          weight: Font.Bold
          color: parent.muted ? root.inkDim : root.ink
        }
      }

      // Notifications bell (only subtle dot/unread when active)
      Item {
        visible: root.cfg.status.notifications
        anchors.verticalCenter: parent.verticalCenter
        width: notifIcon.implicitWidth
        height: notifIcon.implicitHeight
        MIcon {
          id: notifIcon
          anchors.centerIn: parent
          text: NotifService.dnd ? "notifications_off" : NotifService.count > 0 ? "notifications_unread" : "notifications"
          size: Tk.iconSize.medium
          fill: NotifService.count > 0 || NotifService.dnd ? 1 : 0
          color: NotifService.dnd ? root.redCol : (NotifService.count > 0 ? root.accent : root.inkSecondary)
        }
        MouseArea {
          anchors.fill: parent
          cursorShape: Qt.PointingHandCursor
          onClicked: root.host.toggle("sidebar")
        }
      }
    }

    // Adjustment button: opens bar style/layout popout so user can switch back
    // to Glass or tweak options anytime.
    Rectangle {
      id: themeChip
      visible: !!root.ml4wCfg.showTools
      anchors.verticalCenter: parent.verticalCenter
      width: Math.max(22, root.height - Tk.px(16))
      height: width
      radius: Tk.px(4)
      color: (themeMouse.containsMouse || root.scope.popout === "barThemes") ? root.minimapBg : "transparent"
      border.width: (themeMouse.containsMouse || root.scope.popout === "barThemes") ? 1 : 0
      border.color: root.scope.popout === "barThemes" ? root.accent : root.barBorder

      MIcon {
        anchors.centerIn: parent
        text: "dashboard_customize"
        size: Tk.iconSize.small + 1
        color: root.scope.popout === "barThemes" ? root.accent : root.inkSecondary
        fill: root.scope.popout === "barThemes" ? 1 : 0
      }
      MouseArea {
        id: themeMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        onEntered: root.host.showTooltip(themeChip, "Bar style & layout\nLeft: Switch · Middle: Settings")
        onExited: root.host.hideTooltip(themeChip)
        onClicked: e => {
          root.host.hideTooltip(themeChip)
          if (e.button === Qt.MiddleButton) root.host.toggle("settings", "taskbar")
          else if (root.scope.popout === "barThemes") root.scope.popout = ""
          else root.scope.openPopoutKeys("barThemes")
        }
      }
    }

    // Thin vertical divider before stacked clock
    Rectangle {
      anchors.verticalCenter: parent.verticalCenter
      width: 1
      height: Math.max(16, root.height - Tk.px(18))
      color: root.minimapWin
    }

    // Stacked two-line clock (click opens Calendar/Dashboard anchored here)
    Item {
      id: clockChip
      anchors.verticalCenter: parent.verticalCenter
      implicitWidth: clockCol.implicitWidth
      implicitHeight: clockCol.implicitHeight

      Column {
        id: clockCol
        anchors.centerIn: parent
        spacing: -2

        MText {
          anchors.right: parent.right
          text: Sys.hour(clock.date) + ":" + Qt.formatTime(clock.date, "mm") + (Sys.h12 ? " " + Qt.formatTime(clock.date, "AP").toLowerCase() : "")
          font.pointSize: Tk.label.large
          weight: Font.Bold
          color: root.ink
        }
        MText {
          anchors.right: parent.right
          text: Qt.formatDate(clock.date, "yyyy-MM-dd")
          font.pointSize: Math.max(8, Tk.label.small)
          color: root.inkSecondary
        }
      }
      MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: e => root.host.toggle(e.button === Qt.RightButton ? "sidebar" : "dashboard")
      }
    }
  }
}
