import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Services.SystemTray
import Quickshell.Services.UPower
import Quickshell.Services.Pipewire
import Quickshell.Bluetooth
import "../.."
import "../../core/BarThemes.js" as BarThemes

// ML4W-styled top bar for Omacale (strictly in Quickshell).
// Supports floating glass/transparent islands, 2px outlined modern capsules,
// classic contrasting badges, and minimal translucent strips — while keeping
// every Omacale drawer, popout, hotkey and hosted plugin intact.
Item {
  id: root

  required property var screen
  required property var host
  required property var scope
  property bool vertical: false

  readonly property var cfg: Config.o.bar
  readonly property var ml4wCfg: Config.o.bar.ml4w
  readonly property var theme: BarThemes.resolve(ml4wCfg.theme, Colours, ml4wCfg.layout)
  readonly property string layoutMode: theme.layout // "left-ws" | "center-ws" | "modern"

  readonly property int barH: Tk.ml4wBarInner
  readonly property int topPad: Math.round(theme.topMargin * Tk.uiScale)
  readonly property int bottomPad: Math.round(theme.bottomMargin * Tk.uiScale)
  readonly property int sidePad: Math.round(theme.sideMargin * Tk.uiScale)
  readonly property int modGap: theme.useIslands ? Tk.px(8) : Tk.px(6)
  readonly property int innerPad: Tk.px(10)

  implicitHeight: barH + topPad + bottomPad

  // Live CPU/RAM feed when hardware chip is shown
  property bool hwHeld: false
  readonly property bool wantHw: !!ml4wCfg.showHardware
  function syncHw(want) {
    if (want === hwHeld) return
    hwHeld = want
    Sys.resourcesWanted += want ? 1 : -1
  }
  onWantHwChanged: syncHw(wantHw)
  Component.onCompleted: syncHw(wantHw)
  Component.onDestruction: syncHw(false)

  // Space budget tracking for tray/plugin overflow
  readonly property real groupsExpanded: trayPill.expanded || pluginPill.expanded
  readonly property real freeCenterLeft: leftIsland.x + leftIsland.width + Tk.px(10)
  readonly property real freeCenterRight: rightIsland.x - Tk.px(10)
  readonly property real availableCenterW: Math.max(Tk.px(60), freeCenterRight - freeCenterLeft)
  // Acyclic right-side budget (never reads centerIsland or rightIsland, avoiding any QML binding loop)
  readonly property real rightFixedW: (hardwareChip.visible ? hardwareChip.implicitWidth + modGap : 0)
    + (statusChip.visible ? statusChip.implicitWidth + modGap : 0)
    + (layoutMode === "modern" ? clockChip.implicitWidth + modGap : 0)
    + (themeChip.visible ? themeChip.implicitWidth + modGap : 0)
    + (powerChip.visible ? powerChip.implicitWidth + modGap : 0)
  readonly property real budget: Math.max(Tk.px(110), band.width - leftIsland.implicitWidth - rightFixedW - Tk.px(110))
  readonly property bool trayOverBudget: trayPill.visible && trayPill.fullLen + pluginPill.collapsedLen > Math.max(Tk.px(180), root.width * 0.32)
  readonly property real trayReserve: !trayPill.visible ? 0 : trayPill.compact ? trayPill.collapsedLen : trayPill.fullLen

  function centreOf(item) {
    if (!item) return width / 2
    return Math.round(item.mapToItem(root, item.width / 2, 0).x)
  }

  // Reactive horizontal center of the clock chip across all bar layouts so
  // the Dashboard/Calendar opens aligned under wherever the time button lives.
  readonly property real dashAnchorX: {
    // Declare explicit layout dependencies so switching layouts re-evaluates dx.
    void(root.layoutMode)
    void(leftIsland.x); void(leftIsland.width)
    void(centerIsland.x); void(centerIsland.width)
    void(rightIsland.x); void(rightIsland.width)
    void(clockChip.x); void(clockChip.width)
    if (!clockChip || !clockChip.visible) return -1
    if (root.layoutMode === "left-ws")
      return Math.round(centerIsland.x + centerIsland.width / 2)
    if (root.layoutMode === "modern")
      return Math.round(rightIsland.x + rightIsland.width - (powerChip.visible ? powerChip.width + root.modGap : 0) - (themeChip.visible ? themeChip.width + root.modGap : 0) - clockChip.width / 2)
    // center-ws & right-ws: clock sits inside leftIsland
    return Math.round(clockChip.mapToItem(root, clockChip.width / 2, 0).x)
  }
  function clockCenterX() {
    return dashAnchorX
  }

  function hitX(item, x) {
    if (!item || !item.visible || item.width <= 0) return false
    const p = item.mapToItem(root, 0, 0)
    return x >= p.x - 4 && x <= p.x + item.width + 4
  }

  function statusPopouts() {
    const out = []
    for (let i = 0; i < statusRow.children.length; i++) {
      const c = statusRow.children[i]
      if (c.visible && c.popout && out.indexOf(c.popout) < 0)
        out.push(c.popout)
    }
    return out
  }

  function popoutCenterFor(name) {
    if (name === "barThemes" && themeChip.visible) return centreOf(themeChip)
    if (name === "traymenu" && cursorStop && cursorStop.kind === "tray") return centreOf(cursorStop.item)
    if (name === "activewindow" && activeWinChip.visible) return centreOf(activeWinChip)
    for (let i = 0; i < statusRow.children.length; i++) {
      const c = statusRow.children[i]
      if (c.visible && c.popout === name) return centreOf(c)
    }
    return width / 2
  }

  function popoutAt(x) {
    if (cfg.popouts.statusIcons && statusChip.visible) {
      for (let i = 0; i < statusRow.children.length; i++) {
        const c = statusRow.children[i]
        if (!c.visible || !c.popout) continue
        if (hitX(c, x)) return { name: c.popout, center: centreOf(c) }
      }
    }
    if (cfg.popouts.tray && trayPill.visible && (!trayPill.compact || trayPill.expanded) && hitX(trayRow, x)) {
      for (let i = 0; i < trayRep.count; i++) {
        const it = trayRep.itemAt(i)
        if (hitX(it, x)) return { name: "traymenu", index: i, item: it.modelData, center: centreOf(it) }
      }
    }
    if (cfg.popouts.activeWindow && activeWinChip.visible && Sys.activeToplevel && hitX(activeWinChip, x)) {
      return { name: "activewindow", center: centreOf(activeWinChip) }
    }
    return null
  }

  function hoverAt(x, onBar) {
    const onTray = onBar && trayPill.visible && hitX(trayPill, x)
    if (onTray) {
      collapseTrayTimer.stop()
      if (trayPill.compact) trayPill.expanded = true
    } else if (trayPill.expanded && !collapseTrayTimer.running) {
      collapseTrayTimer.start()
    }

    const onPlugin = onBar && pluginPill.visible && hitX(pluginPill, x)
    if (onPlugin) {
      collapsePluginsTimer.stop()
      if (pluginPill.overflowCount > 0) pluginPill.expanded = true
    } else if (pluginPill.expanded && !collapsePluginsTimer.running) {
      collapsePluginsTimer.start()
    }
  }

  function scrollBy(flick, dy) {
    const step = (cellRef.implicitWidth + Tk.spacing.medium / 2) * dy / 120
    flick.contentX = Math.max(0, Math.min(flick.contentWidth - flick.width, flick.contentX - step))
  }

  function handleWheel(x, dy) {
    if (hitX(workspaces, x)) { workspaces.scroll(dy); return }
    if (trayPill.visible && trayFlick.visible && trayFlick.interactive && hitX(trayFlick, x)) {
      scrollBy(trayFlick, dy); return
    }
    const svc = Config.o.services
    if (x < width / 2) {
      if (cfg.scroll.volume) Quickshell.execDetached(["omarchy-audio-output-volume", (dy > 0 ? "+" : "-") + svc.volumeStep])
    } else {
      if (cfg.scroll.brightness) Quickshell.execDetached(["omarchy-brightness-display", dy > 0 ? "+" + svc.brightnessStep + "%" : svc.brightnessStep + "%-"])
    }
  }

  // ------------------------------------------------------ keyboard bar focus
  property bool keyMode: false
  property var cursorStop: null
  property int cursorIndex: -1

  function navStops() {
    const out = []
    const add = (item, act, extra) => {
      if (item && item.visible && item.width > 0 && item.height > 0)
        out.push(Object.assign({ item: item, act: act }, extra || {}))
    }
    if (appsChip.visible) add(appsChip, () => root.leaveFor("launcher"))
    for (const ws of workspaces.navItems())
      add(ws, () => root.scope.switchWorkspace(ws.wsId), { kind: "workspace", wsId: ws.wsId })
    if (activeWinChip.visible && Sys.activeToplevel)
      add(activeWinChip, () => root.scope.openPopoutKeys("activewindow"))
    if (clockChip.visible) add(clockChip, () => root.leaveFor("dashboard"))
    if (hardwareChip.visible) add(hardwareChip, () => root.leaveFor("dashboard", "performance"))
    if (pluginPill.visible && pluginPill.anyShown) {
      for (let i = 0; i < pluginRep.count; i++) {
        const slot = pluginRep.itemAt(i)
        if (slot && slot.shown && slot.activeItem)
          out.push({ item: slot, kind: "plugin", act: () => root.openPlugin(slot) })
      }
    }
    if (trayPill.visible) {
      for (let i = 0; i < trayRep.count; i++) {
        const it = trayRep.itemAt(i)
        if (it) out.push({ item: it, kind: "tray", tray: it.modelData, act: () => it.modelData.activate() })
      }
    }
    if (themeChip.visible) add(themeChip, () => root.scope.openPopoutKeys("barThemes"))
    for (let i = 0; i < statusRow.children.length; i++) {
      const c = statusRow.children[i]
      if (!c.visible || c instanceof Repeater) continue
      if (c.popout && c.popout !== "update") add(c, () => root.scope.openPopoutKeys(c.popout))
      else {
        const area = [...c.children].find(k => k instanceof MouseArea)
        if (area) add(c, () => { root.scope.barFocus = false; area.clicked(null) })
      }
    }
    if (powerChip.visible) add(powerChip, () => root.leaveFor("session"))
    return out
  }

  function sameStop(a, b) { return !!a && !!b && a.item === b.item }
  function setStop(s, i) {
    cursorStop = s
    cursorIndex = i
    const inTray = !!s && s.kind === "tray"
    if (inTray) { collapseTrayTimer.stop(); if (trayPill.compact) trayPill.expanded = true }
    else if (trayPill.expanded) collapseTrayTimer.restart()
    const inPlugins = !!s && s.kind === "plugin"
    if (inPlugins) { collapsePluginsTimer.stop(); if (pluginPill.overflowCount > 0) pluginPill.expanded = true }
    else if (pluginPill.expanded) collapsePluginsTimer.restart()
  }
  function stepStop(d) {
    const stops = navStops()
    if (!stops.length) return
    let i = stops.findIndex(s => sameStop(s, cursorStop))
    if (i < 0) i = Math.max(-1, Math.min(stops.length, cursorIndex) - (d > 0 ? 1 : 0))
    i = Math.max(0, Math.min(stops.length - 1, i + d))
    setStop(stops[i], i)
  }
  function startCursor() {
    const stops = navStops()
    const i = Math.max(0, stops.findIndex(s => s.kind === "workspace" && s.wsId === workspaces.activeId))
    setStop(stops[i] || null, stops.length ? i : -1)
  }
  function takeKeys() { forceActiveFocus() }
  onKeyModeChanged: {
    if (keyMode) startCursor()
    else setStop(null, -1)
  }
  function leaveFor(name, arg) {
    scope.barFocus = false
    host.toggle(name, arg)
  }
  function openPlugin(slot) {
    scope.barFocus = false
    const it = slot.activeItem
    if (typeof it.toggle === "function") it.toggle()
    else if (typeof it.open === "function") it.open()
  }
  function openTrayMenu(stop) {
    if (!stop || !stop.tray || !stop.tray.hasMenu) return
    scope.trayItem = stop.tray
    scope.openPopoutKeys("traymenu")
  }

  KeyNav {
    id: barKeys
    onMoveRequested: (dx, dy) => root.stepStop(dx + dy > 0 ? 1 : -1)
    onActivateRequested: if (root.cursorStop) root.cursorStop.act()
    onCloseRequested: root.scope.barFocus = false
    onTabRequested: d => root.stepStop(d)
  }
  Keys.onPressed: e => {
    if (e.key === Qt.Key_Menu || (e.key === Qt.Key_F10 && (e.modifiers & Qt.ShiftModifier))) {
      if (root.cursorStop && root.cursorStop.kind === "tray") root.openTrayMenu(root.cursorStop)
      e.accepted = true
      return
    }
    if (e.text >= "1" && e.text <= "9" && e.text.length === 1) {
      const n = Number(e.text)
      if (n <= workspaces.shown) root.scope.switchWorkspace(workspaces.groupOffset + n)
      e.accepted = true
      return
    }
    barKeys.handle(e)
  }

  SystemClock { id: clock; precision: root.cfg.clock.showSeconds ? SystemClock.Seconds : SystemClock.Minutes }
  PwObjectTracker { objects: [Pipewire.defaultAudioSink, Pipewire.defaultAudioSource] }
  MIcon { id: cellRef; visible: false; text: "extension" }

  // Full-width backdrop for ml4w-minimal
  Rectangle {
    anchors.fill: parent
    visible: root.theme.useFullStrip
    color: root.theme.barBg
    Behavior on color { CAnim {} }
    Rectangle {
      anchors.left: parent.left
      anchors.right: parent.right
      anchors.bottom: parent.bottom
      height: 1
      color: root.theme.barBottomBorder
    }
  }

  // Content area inset by ML4W top/bottom/side margins
  Item {
    id: band
    anchors.fill: parent
    anchors.topMargin: root.topPad
    anchors.bottomMargin: root.bottomPad
    anchors.leftMargin: root.sidePad + (root.theme.useFullStrip ? Tk.px(8) : 0)
    anchors.rightMargin: root.sidePad + (root.theme.useFullStrip ? Tk.px(8) : 0)

    // ==================================================== LEFT ISLAND
    Ml4wSurface {
      id: leftIsland
      role: "island"
      theme: root.theme
      contentItem: leftRow
      anchors.left: parent.left
      anchors.verticalCenter: parent.verticalCenter
      implicitWidth: leftRow.implicitWidth + (root.theme.useIslands ? Tk.px(12) : 0)
      implicitHeight: root.barH

      Row {
        id: leftRow
        anchors.centerIn: parent
        spacing: root.modGap
        height: root.barH

        // Apps / Launcher Badge
        Ml4wSurface {
          id: appsChip
          visible: root.cfg.logo
          role: "badge"
          badgeKind: "app"
          theme: root.theme
          hovered: appsMouse.containsMouse
          contentItem: appsInner
          anchors.verticalCenter: parent.verticalCenter
          implicitWidth: appsInner.implicitWidth + (root.theme.useCapsules || appsChip.hovered ? Tk.px(16) : Tk.px(8))
          implicitHeight: root.theme.useCapsules ? root.barH - Tk.px(4) : root.barH - Tk.px(6)

          Row {
            id: appsInner
            anchors.centerIn: parent
            spacing: Tk.px(6)
            LogoIcon {
              id: logo
              anchors.verticalCenter: parent.verticalCenter
              width: Math.round(Tk.body.large * 1.05)
              height: width
              value: root.cfg.logoIcon
              size: width
              colour: root.theme.appBadgeInk
            }
            MText {
              visible: !!root.ml4wCfg.showAppsLabel
              anchors.verticalCenter: parent.verticalCenter
              text: "Apps"
              font.pointSize: Tk.body.small
              weight: Font.DemiBold
              color: root.theme.appBadgeInk
            }
          }
          MouseArea {
            id: appsMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onEntered: root.host.showTooltip(appsChip, "Left: Launcher · Right: Settings")
            onExited: root.host.hideTooltip(appsChip)
            onClicked: e => root.host.toggle(e.button === Qt.RightButton ? "settings" : "launcher")
          }
        }

        // Dynamic secondary slot on Left (holds Workspaces in left-ws/modern, Clock in center-ws/right-ws)
        Item {
          id: leftSecondarySlot
          anchors.verticalCenter: parent.verticalCenter
          implicitWidth: (root.layoutMode === "center-ws" || root.layoutMode === "right-ws") ? clockChip.implicitWidth : workspaces.implicitWidth
          implicitHeight: root.barH
          visible: implicitWidth > 0
        }
      }
    }

    // ==================================================== CENTER ISLAND
    Ml4wSurface {
      id: centerIsland
      role: "island"
      theme: root.theme
      contentItem: centerRow
      readonly property real bandMinX: leftIsland.x + leftIsland.width + Tk.px(10)
      readonly property real bandMaxX: rightIsland.x - Tk.px(10)
      readonly property real idealX: Math.round((band.width - width) / 2)
      x: Math.max(bandMinX, Math.min(idealX, bandMaxX - width))
      anchors.verticalCenter: parent.verticalCenter
      readonly property bool hasContent: centerRow.implicitWidth > 0.5
      visible: hasContent
      implicitWidth: Math.min(root.availableCenterW, centerRow.implicitWidth + (root.theme.useIslands ? Tk.px(16) : 0))
      implicitHeight: root.barH

      Row {
        id: centerRow
        anchors.centerIn: parent
        spacing: root.modGap
        height: root.barH

        Item {
          id: centerSlot
          anchors.verticalCenter: parent.verticalCenter
          implicitWidth: root.layoutMode === "center-ws" ? workspaces.implicitWidth
            : root.layoutMode === "left-ws" ? clockChip.implicitWidth
            : (activeWinChip.visible ? activeWinChip.implicitWidth : 0)
          implicitHeight: root.barH
          visible: implicitWidth > 0
        }
      }
    }

    // ==================================================== RIGHT ISLAND
    Ml4wSurface {
      id: rightIsland
      role: "island"
      theme: root.theme
      contentItem: rightRow
      anchors.right: parent.right
      anchors.verticalCenter: parent.verticalCenter
      implicitWidth: rightRow.implicitWidth + (root.theme.useIslands ? Tk.px(16) : 0)
      implicitHeight: root.barH

      Row {
        id: rightRow
        anchors.centerIn: parent
        spacing: root.modGap
        height: root.barH

        // Hardware CPU / RAM capsule (ML4W group/hardware)
        Ml4wSurface {
          id: hardwareChip
          visible: !!root.ml4wCfg.showHardware
          role: "module"
          theme: root.theme
          hovered: hwMouse.containsMouse
          contentItem: hwRow
          anchors.verticalCenter: parent.verticalCenter
          implicitWidth: hwRow.implicitWidth + (root.theme.useCapsules || hardwareChip.hovered ? Tk.px(16) : Tk.px(8))
          implicitHeight: root.theme.useCapsules ? root.barH - Tk.px(4) : root.barH - Tk.px(6)

          Row {
            id: hwRow
            anchors.centerIn: parent
            spacing: Tk.px(6)
            MIcon {
              anchors.verticalCenter: parent.verticalCenter
              text: "memory"
              size: Math.max(13, Tk.iconSize.small - 1)
              color: root.theme.moduleAccent
            }
            MText {
              anchors.verticalCenter: parent.verticalCenter
              text: "C " + Math.round(Sys.cpu * 100) + "%"
              font.family: Tk.mono
              font.pointSize: Tk.body.small * 0.92
              weight: Font.Medium
              color: root.theme.moduleInk
            }
            MText {
              anchors.verticalCenter: parent.verticalCenter
              text: "|"
              font.pointSize: Tk.body.small * 0.85
              color: root.theme.moduleSubInk
            }
            MText {
              anchors.verticalCenter: parent.verticalCenter
              text: "M " + Math.round(Sys.mem * 100) + "%"
              font.family: Tk.mono
              font.pointSize: Tk.body.small * 0.92
              weight: Font.Medium
              color: root.theme.moduleInk
            }
          }
          MouseArea {
            id: hwMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onEntered: root.host.showTooltip(hardwareChip, "CPU " + Math.round(Sys.cpu * 100) + "% · RAM " + Sys.memUsedGb.toFixed(1) + "/" + Sys.memTotalGb.toFixed(0) + " GiB")
            onExited: root.host.hideTooltip(hardwareChip)
            onClicked: root.host.toggle("dashboard", "performance")
          }
        }

        // 3rd-party Omarchy plugins pill (agx.screen-time, glafeara.languages, ...)
        Ml4wSurface {
          id: pluginPill
          role: "module"
          theme: root.theme
          contentItem: pluginFlick
          anchors.verticalCenter: parent.verticalCenter

          readonly property var pluginsList: root.host.thirdPartyPlugins || []
          readonly property var unpinned: root.cfg.plugins.unpinned
          readonly property real endPad: root.theme.useCapsules ? Tk.px(10) : Tk.px(6)
          readonly property real listLen: pluginCol.implicitWidth
          readonly property bool anyShown: listLen - endPad * 2 > 0.5
          property bool expanded: false
          onOverflowCountChanged: if (overflowCount === 0) expanded = false

          property int overflowCount: 0
          property real pinnedLen: 0
          function recount() { countTimer.restart() }
          Timer {
            id: countTimer
            interval: 0
            onTriggered: {
              let n = 0, h = 0
              for (let i = 0; i < pluginRep.count; i++) {
                const slot = pluginRep.itemAt(i)
                if (!slot || !slot.shown) continue
                if (slot.pinned) h += Math.round(slot.visualLen) + pluginCol.gapPx
                else n++
              }
              pluginPill.overflowCount = n
              pluginPill.pinnedLen = h
            }
          }
          readonly property real collapsedLen: overflowCount === 0 && pinnedLen === 0 ? 0
            : endPad * 2 + pinnedLen + (overflowCount > 0 ? overflowIcon.implicitWidth : -pluginCol.gapPx)

          visible: root.cfg.plugins.enabled !== false && pluginsList.length > 0 && anyShown
          readonly property real minLen: endPad * 2 + cellRef.implicitWidth
          readonly property real sizeLen: anyShown ? Math.min(Math.max(minLen, root.budget - root.trayReserve), listLen) : 0
          implicitWidth: Math.max(0, sizeLen)
          implicitHeight: root.theme.useCapsules ? root.barH - Tk.px(2) : root.barH - Tk.px(4)
          Behavior on implicitWidth { Anim {} }

          Timer {
            id: collapsePluginsTimer
            interval: 400
            onTriggered: pluginPill.expanded = false
          }

          MFlickable {
            id: pluginFlick
            clip: true
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            height: Tk.barInner
            contentWidth: pluginCol.implicitWidth
            contentHeight: height
            interactive: contentWidth > width + 0.5

            Grid {
              id: pluginCol
              readonly property real gapPx: Tk.spacing.medium / 2
              width: implicitWidth
              height: parent.height
              columns: 1000
              leftPadding: pluginPill.endPad
              rightPadding: pluginPill.endPad
              spacing: gapPx

              Repeater {
                id: pluginRep
                model: pluginPill.pluginsList

                BarWidgetSlot {
                  required property var modelData
                  pinned: pluginPill.unpinned.indexOf(moduleName) < 0
                  entry: modelData
                  host: root.host
                  vertical: false
                  cellLen: cellRef.implicitWidth
                  collapsed: !pinned && !pluginPill.expanded
                  onShownChanged: pluginPill.recount()
                  onPinnedChanged: pluginPill.recount()
                  onVisualLenChanged: pluginPill.recount()
                  Component.onCompleted: pluginPill.recount()
                  Component.onDestruction: pluginPill.recount()
                }
              }

              Item {
                width: pluginPill.overflowCount > 0 ? overflowIcon.implicitWidth : 0
                height: parent.height
                MIcon {
                  id: overflowIcon
                  anchors.centerIn: parent
                  visible: pluginPill.overflowCount > 0
                  text: "chevron_left"
                  size: Tk.iconSize.medium
                  color: root.theme.moduleSubInk
                  rotation: pluginPill.expanded ? 180 : 0
                  Behavior on rotation { Anim {} }
                }
                MouseArea {
                  anchors.fill: parent
                  enabled: pluginPill.overflowCount > 0
                  cursorShape: Qt.PointingHandCursor
                  onClicked: { collapsePluginsTimer.stop(); pluginPill.expanded = !pluginPill.expanded }
                }
              }
            }
          }

          MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.NoButton
            onWheel: e => {
              if (!pluginFlick.interactive) { e.accepted = false; return }
              root.scrollBy(pluginFlick, e.angleDelta.y)
            }
          }
        }

        // System Tray
        Ml4wSurface {
          id: trayPill
          role: "module"
          theme: root.theme
          contentItem: trayRowWrap
          anchors.verticalCenter: parent.verticalCenter

          readonly property var trayItems: SystemTray.items.values.filter(i => i.status !== Status.Passive
            && root.cfg.tray.hiddenIcons.indexOf(i.id) < 0)
          readonly property int pad: root.theme.useCapsules ? Tk.px(10) : Tk.px(5)
          readonly property int gapN: Tk.px(6)
          visible: root.cfg.tray.enabled && trayItems.length > 0
          readonly property bool compact: root.cfg.tray.compact || root.trayOverBudget
          property bool expanded: false
          onCompactChanged: if (!compact) expanded = false

          readonly property real chevronLen: expandTrayIcon.implicitWidth
          readonly property real listLen: trayRow.implicitWidth
          readonly property real fullLen: listLen + pad * 2
          readonly property real collapsedLen: Math.max(Tk.px(24), chevronLen + pad * 2)
          readonly property real sizeLen: !visible ? 0 : !compact ? fullLen : !expanded ? collapsedLen
            : Math.max(collapsedLen, Math.min(chevronLen + listLen + gapN + pad * 2, root.budget - pluginPill.width))

          implicitWidth: sizeLen
          implicitHeight: root.theme.useCapsules ? root.barH - Tk.px(4) : root.barH - Tk.px(6)
          Behavior on implicitWidth { Anim {} }

          Connections {
            target: root.scope
            function onPopoutChanged() { if (root.scope.popout === "") collapseTrayTimer.restart() }
          }
          Timer {
            id: collapseTrayTimer
            interval: 400
            onTriggered: if (root.scope.popout !== "traymenu") trayPill.expanded = false
          }

          Item {
            id: trayRowWrap
            anchors.fill: parent
            clip: true

            MFlickable {
              id: trayFlick
              x: trayPill.pad
              y: 0
              readonly property real room: Math.max(0, parent.width - trayPill.pad - (trayPill.compact ? trayPill.chevronLen + trayPill.gapN : trayPill.pad))
              width: room
              height: parent.height
              contentWidth: trayRow.implicitWidth
              contentHeight: height
              interactive: contentWidth > width + 0.5
              clip: true

              Row {
                id: trayRow
                anchors.verticalCenter: parent.verticalCenter
                spacing: Tk.spacing.small
                opacity: !trayPill.compact || trayPill.expanded ? 1 : 0
                Behavior on opacity { Anim { type: "effects" } }

                Repeater {
                  id: trayRep
                  model: trayPill.trayItems
                  MouseArea {
                    required property var modelData
                    implicitWidth: Tk.body.small * 1.9
                    implicitHeight: Tk.body.small * 1.9
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    cursorShape: Qt.PointingHandCursor
                    onClicked: function(e) { if (e.button === Qt.LeftButton) modelData.activate(); else modelData.secondaryActivate() }
                    ColouredIcon {
                      anchors.fill: parent
                      visible: root.cfg.tray.recolour
                      colour: root.theme.moduleInk
                      source: trayImg.source
                    }
                    Image {
                      id: trayImg
                      anchors.fill: parent
                      visible: !root.cfg.tray.recolour
                      source: {
                        let icon = parent.modelData.icon
                        if (icon.indexOf("?path=") >= 0) {
                          const [name, path] = icon.split("?path=")
                          icon = "file://" + path + "/" + name.slice(name.lastIndexOf("/") + 1)
                        }
                        return icon
                      }
                      sourceSize.width: width * 2
                      sourceSize.height: height * 2
                      smooth: true
                      mipmap: true
                    }
                  }
                }
              }
            }

            MIcon {
              id: expandTrayIcon
              visible: trayPill.compact
              anchors.right: parent.right
              anchors.rightMargin: trayPill.pad / 2
              anchors.verticalCenter: parent.verticalCenter
              text: "chevron_left"
              size: Tk.iconSize.medium
              color: root.theme.moduleSubInk
              rotation: trayPill.expanded ? 180 : 0
              Behavior on rotation { Anim {} }
              MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: { collapseTrayTimer.stop(); trayPill.expanded = !trayPill.expanded }
              }
            }
          }
        }

        // Status Icons Capsule (Audio, BT, Net, Battery, Updates, Notifs, Locks)
        Ml4wSurface {
          id: statusChip
          role: "module"
          theme: root.theme
          contentItem: statusRow
          anchors.verticalCenter: parent.verticalCenter

          readonly property var st: root.cfg.status
          visible: (st.keepAwake && IdleService.enabled) || (st.update && UpdateService.available)
            || RecordService.running || st.notifications
            || (st.lockStatus && (root.host.capsLock || root.host.numLock || lockRow.visible))
            || st.audio || st.microphone || st.kbLayout || st.network || st.bluetooth || st.battery
          implicitWidth: statusRow.implicitWidth + (root.theme.useCapsules ? Tk.px(16) : Tk.px(8))
          implicitHeight: root.theme.useCapsules ? root.barH - Tk.px(4) : root.barH - Tk.px(6)

          Row {
            id: statusRow
            anchors.centerIn: parent
            spacing: Tk.px(8)

            MIcon {
              visible: root.cfg.status.keepAwake && IdleService.enabled
              anchors.verticalCenter: parent.verticalCenter
              text: "coffee"
              color: root.theme.moduleAccent
              fill: 1
              MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: root.host.toggle("utilities")
              }
            }

            MIcon {
              readonly property string popout: "update"
              visible: root.cfg.status.update && UpdateService.available
              anchors.verticalCenter: parent.verticalCenter
              animate: true
              text: UpdateService.running ? "downloading" : "system_update_alt"
              color: root.theme.moduleAccent
              fill: 1
              MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: UpdateService.update()
              }
            }

            MIcon {
              visible: RecordService.running
              anchors.verticalCenter: parent.verticalCenter
              text: "fiber_manual_record"
              color: root.theme.urgentColor
              fill: 1
              SequentialAnimation on opacity {
                running: RecordService.running
                loops: Animation.Infinite
                NumberAnimation { from: 1; to: 0.2; duration: 600 }
                NumberAnimation { from: 0.2; to: 1; duration: 600 }
              }
              MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: root.host.toggle("utilities")
              }
            }

            Row {
              id: lockRow
              readonly property string popout: "lockstatus"
              readonly property bool caps: root.host.capsLock
              readonly property bool num: root.host.numLock
              visible: root.cfg.status.lockStatus && (caps || num)
              anchors.verticalCenter: parent.verticalCenter
              spacing: Tk.px(4)
              MIcon {
                visible: lockRow.caps
                anchors.verticalCenter: parent.verticalCenter
                text: "keyboard_capslock_badge"
                color: root.theme.moduleAccent
                fill: 1
              }
              MIcon {
                visible: lockRow.num
                anchors.verticalCenter: parent.verticalCenter
                text: "looks_one"
                color: root.theme.moduleAccent
                fill: 1
              }
            }

            MIcon {
              readonly property string popout: "audio"
              readonly property var sink: Pipewire.defaultAudioSink
              readonly property real vol: sink && sink.audio ? sink.audio.volume : 0
              readonly property bool muted: !sink || !sink.audio || sink.audio.muted
              visible: root.cfg.status.audio
              anchors.verticalCenter: parent.verticalCenter
              animate: true
              text: muted ? "no_sound" : vol >= 0.5 ? "volume_up" : vol > 0 ? "volume_down" : "volume_mute"
              color: muted ? root.theme.moduleSubInk : root.theme.moduleInk
              size: Tk.iconSize.medium
              fill: 1
            }

            MIcon {
              readonly property string popout: "audio"
              readonly property var src: Pipewire.defaultAudioSource
              readonly property bool muted: !src || !src.audio || src.audio.muted
              visible: root.cfg.status.microphone && (!root.cfg.status.microphoneInUseOnly || AudioService.capturing)
              anchors.verticalCenter: parent.verticalCenter
              animate: true
              text: muted ? "mic_off" : "mic"
              color: root.theme.moduleInk
              size: Tk.iconSize.medium
              fill: 1
            }

            MText {
              readonly property string popout: "kblayout"
              visible: root.cfg.status.kbLayout
              anchors.verticalCenter: parent.verticalCenter
              text: root.cfg.status.kbLayout ? KbService.code : ""
              color: root.theme.moduleInk
              font.family: Tk.mono
              font.pointSize: Tk.body.small
            }

            MIcon {
              readonly property string popout: "network"
              visible: root.cfg.status.network
              anchors.verticalCenter: parent.verticalCenter
              animate: true
              text: Sys.ethernet ? "cable" : Sys.wifi ? Sys.networkIcon(Sys.strength) : "wifi_off"
              color: Sys.ethernet || Sys.wifi ? root.theme.moduleInk : root.theme.urgentColor
            }

            Row {
              readonly property string popout: "bluetooth"
              visible: root.cfg.status.bluetooth && (!root.cfg.status.bluetoothConnectedOnly || Bluetooth.devices.values.some(d => d.connected))
              anchors.verticalCenter: parent.verticalCenter
              spacing: Tk.px(3)
              MIcon {
                anchors.verticalCenter: parent.verticalCenter
                animate: true
                readonly property var adapter: Bluetooth.defaultAdapter
                text: !adapter || !adapter.enabled ? "bluetooth_disabled"
                  : Bluetooth.devices.values.some(d => d.connected) ? "bluetooth_connected" : "bluetooth"
                color: !adapter || !adapter.enabled ? root.theme.moduleSubInk : root.theme.moduleInk
              }
              Repeater {
                model: Bluetooth.devices.values.filter(d => d.state !== BluetoothDeviceState.Disconnected)
                MIcon {
                  required property var modelData
                  anchors.verticalCenter: parent.verticalCenter
                  text: Sys.bluetoothIcon(modelData.icon)
                  color: root.theme.moduleAccent
                  fill: 1
                }
              }
            }

            Row {
              readonly property string popout: "battery"
              visible: root.cfg.status.battery
              readonly property var dev: UPower.displayDevice
              readonly property bool laptop: dev && dev.isLaptopBattery
              readonly property bool charging: dev && [UPowerDeviceState.Charging, UPowerDeviceState.FullyCharged, UPowerDeviceState.PendingCharge].indexOf(dev.state) >= 0
              anchors.verticalCenter: parent.verticalCenter
              spacing: Tk.px(3)
              MIcon {
                anchors.verticalCenter: parent.verticalCenter
                animate: true
                text: !parent.laptop ? (PowerProfiles.profile === PowerProfile.PowerSaver ? "energy_savings_leaf"
                               : PowerProfiles.profile === PowerProfile.Performance ? "rocket_launch" : "balance")
                              : Sys.batteryIcon(parent.dev.percentage, parent.charging)
                color: !UPower.onBattery || !parent.dev || parent.dev.percentage > 0.2 ? root.theme.moduleInk : root.theme.urgentColor
                fill: 1
              }
              MText {
                visible: parent.laptop
                anchors.verticalCenter: parent.verticalCenter
                text: parent.dev ? Math.round(parent.dev.percentage * 100) + "%" : ""
                font.pointSize: Tk.body.small * 0.9
                weight: Font.Medium
                color: !UPower.onBattery || !parent.dev || parent.dev.percentage > 0.2 ? root.theme.moduleInk : root.theme.urgentColor
              }
            }

            MIcon {
              visible: root.cfg.status.notifications
              anchors.verticalCenter: parent.verticalCenter
              animate: true
              text: NotifService.dnd ? "notifications_off" : NotifService.count > 0 ? "notifications_unread" : "notifications"
              color: NotifService.dnd ? root.theme.urgentColor : (NotifService.count > 0 ? root.theme.moduleAccent : root.theme.moduleInk)
              fill: NotifService.count > 0 || NotifService.dnd ? 1 : 0
              MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: root.host.toggle("sidebar")
              }
            }
          }
        }

        // Secondary slot on Right (holds Clock in modern, Workspaces in right-ws)
        Item {
          id: rightClockSlot
          anchors.verticalCenter: parent.verticalCenter
          implicitWidth: root.layoutMode === "modern" ? clockChip.implicitWidth
            : root.layoutMode === "right-ws" ? workspaces.implicitWidth : 0
          implicitHeight: root.barH
          visible: implicitWidth > 0
        }

        // Bar Layout Switcher Button (Glass-only style synced with desktop widgets)
        Ml4wSurface {
          id: themeChip
          visible: !!root.ml4wCfg.showTools
          role: "module"
          theme: root.theme
          active: root.scope.popout === "barThemes"
          hovered: themeMouse.containsMouse || root.scope.popout === "barThemes"
          contentItem: themeIcon
          anchors.verticalCenter: parent.verticalCenter
          implicitWidth: root.barH - Tk.px(6)
          implicitHeight: root.theme.useCapsules ? root.barH - Tk.px(4) : root.barH - Tk.px(6)

          MIcon {
            id: themeIcon
            anchors.centerIn: parent
            text: "dashboard_customize"
            size: Tk.iconSize.medium
            color: root.scope.popout === "barThemes" ? root.theme.moduleAccent : root.theme.moduleInk
            fill: root.scope.popout === "barThemes" ? 1 : 0
          }
          MouseArea {
            id: themeMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
            onEntered: root.host.showTooltip(themeChip, "Bar layout: " + root.layoutMode + "\nLeft: Layout · Right: Cycle · Middle: Settings")
            onExited: root.host.hideTooltip(themeChip)
            onClicked: e => {
              root.host.hideTooltip(themeChip)
              if (e.button === Qt.RightButton) {
                const order = ["left-ws", "center-ws", "right-ws", "modern"]
                const idx = order.indexOf(root.layoutMode)
                Config.o.bar.ml4w.layout = order[(idx + 1) % order.length]
              } else if (e.button === Qt.MiddleButton) {
                root.host.toggle("settings", "taskbar")
              } else {
                if (root.scope.popout === "barThemes") root.scope.popout = ""
                else root.scope.openPopoutKeys("barThemes")
              }
            }
          }
        }

        // Power / Session button
        Ml4wSurface {
          id: powerChip
          visible: root.cfg.power
          role: "module"
          theme: root.theme
          hovered: powerMouse.containsMouse
          contentItem: powerIcon
          anchors.verticalCenter: parent.verticalCenter
          implicitWidth: root.barH - Tk.px(6)
          implicitHeight: root.theme.useCapsules ? root.barH - Tk.px(4) : root.barH - Tk.px(6)

          MIcon {
            id: powerIcon
            anchors.centerIn: parent
            text: "power_settings_new"
            color: root.theme.urgentColor
            weight: 700
          }
          MouseArea {
            id: powerMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onEntered: root.host.showTooltip(powerChip, "Session menu")
            onExited: root.host.hideTooltip(powerChip)
            onClicked: root.host.toggle("session")
          }
        }
      }
    }
  }

  // ==================================================== MOVABLE MODULES
  // Kept as persistent singletons and reparented smoothly into leftSecondarySlot,
  // centerSlot, or rightClockSlot per theme layout without rebuilding state.

  Ml4wWorkspaces {
    id: workspaces
    parent: root.layoutMode === "center-ws" ? centerSlot
      : root.layoutMode === "right-ws" ? rightClockSlot
      : leftSecondarySlot
    anchors.verticalCenter: parent.verticalCenter
    screen: root.screen
    theme: root.theme
    iconsFit: root.width > 950
  }

  Ml4wSurface {
    id: clockChip
    parent: root.layoutMode === "left-ws" ? centerSlot
      : (root.layoutMode === "center-ws" || root.layoutMode === "right-ws") ? leftSecondarySlot
      : rightClockSlot
    anchors.verticalCenter: parent.verticalCenter
    role: "badge"
    badgeKind: "clock"
    theme: root.theme
    hovered: clockMouse.containsMouse
    contentItem: clockRow
    implicitWidth: clockRow.implicitWidth + (root.theme.useCapsules || clockChip.hovered ? Tk.px(16) : Tk.px(10))
    implicitHeight: root.theme.useCapsules ? root.barH - Tk.px(4) : root.barH - Tk.px(6)

    Row {
      id: clockRow
      anchors.centerIn: parent
      spacing: Tk.spacing.extraSmall

      MIcon {
        visible: root.cfg.clock.showIcon
        anchors.verticalCenter: parent.verticalCenter
        text: "calendar_month"
        size: Tk.iconSize.small
        color: root.theme.clockBadgeInk
      }
      MText {
        visible: root.cfg.clock.showDate
        anchors.verticalCenter: parent.verticalCenter
        text: Qt.formatDate(clock.date, "ddd d")
        font.pointSize: Tk.body.small
        color: root.theme.clockBadgeInk
      }
      MText {
        anchors.verticalCenter: parent.verticalCenter
        text: Sys.hour(clock.date) + ":" + Qt.formatTime(clock.date, "mm") + (root.cfg.clock.showSeconds ? ":" + Qt.formatTime(clock.date, "ss") : "")
        font.pointSize: Tk.body.small * 1.05
        weight: Font.DemiBold
        color: root.theme.clockBadgeInk
      }
      MText {
        visible: Sys.h12
        anchors.verticalCenter: parent.verticalCenter
        text: Qt.formatTime(clock.date, "AP").toLowerCase()
        font.pointSize: Tk.body.small * 0.85
        color: root.theme.clockBadgeInk
      }
    }

    MouseArea {
      id: clockMouse
      anchors.fill: parent
      hoverEnabled: true
      cursorShape: Qt.PointingHandCursor
      acceptedButtons: Qt.LeftButton | Qt.RightButton
      onClicked: e => root.host.toggle(e.button === Qt.RightButton ? "sidebar" : "dashboard")
    }
  }

  Item {
    id: hiddenParking
    visible: false
  }

  Ml4wSurface {
    id: activeWinChip
    parent: root.layoutMode === "modern" ? centerSlot : hiddenParking
    anchors.verticalCenter: parent.verticalCenter
    role: "module"
    theme: root.theme
    hovered: awMouse.containsMouse
    contentItem: awRow
    readonly property var tl: Sys.activeToplevel
    readonly property string title: {
      const t = tl && tl.title ? tl.title : "Desktop"
      if (!root.cfg.activeWindow.compact) return t
      const parts = t.split(/\s+[\-\u2013\u2014]\s+/)
      return parts.length > 1 ? parts[parts.length - 1].trim() : t
    }
    readonly property real chipPad: root.theme.useCapsules || activeWinChip.hovered ? Tk.px(20) : Tk.px(12)
    visible: root.cfg.activeWindow.enabled && root.layoutMode === "modern" && root.availableCenterW >= Tk.px(72)
    implicitWidth: Math.min(root.availableCenterW, awRow.implicitWidth + chipPad)
    implicitHeight: root.theme.useCapsules ? root.barH - Tk.px(4) : root.barH - Tk.px(6)

    TextMetrics {
      id: awMetrics
      font: awText.font
      text: activeWinChip.title
    }
    Row {
      id: awRow
      anchors.centerIn: parent
      spacing: Tk.spacing.small
      MIcon {
        id: awIcon
        anchors.verticalCenter: parent.verticalCenter
        animate: true
        text: Sys.appIcon(activeWinChip.tl && activeWinChip.tl.wayland ? activeWinChip.tl.wayland.appId : "", "desktop_windows")
        size: Tk.iconSize.small
        color: root.theme.moduleAccent
      }
      MText {
        id: awText
        anchors.verticalCenter: parent.verticalCenter
        text: activeWinChip.title
        font.pointSize: Tk.body.small
        weight: Font.Medium
        color: root.theme.moduleInk
        elide: Text.ElideRight
        readonly property real maxW: Math.max(Tk.px(24), root.availableCenterW - activeWinChip.chipPad - awIcon.width - awRow.spacing)
        width: Math.min(Math.ceil(awMetrics.width) + 2, maxW)
      }
    }
    MouseArea {
      id: awMouse
      anchors.fill: parent
      hoverEnabled: true
      cursorShape: Qt.PointingHandCursor
      onClicked: root.host.toggle("windowInfo")
    }
  }

  // Keyboard focus cursor ring
  Rectangle {
    id: barCursor
    readonly property Item target: root.cursorStop ? root.cursorStop.item : null
    readonly property real pad: Tk.px(3)
    readonly property rect r: {
      if (!target) return Qt.rect(0, 0, 0, 0)
      const p = target.mapToItem(root, 0, 0)
      return Qt.rect(p.x, p.y, target.width, target.height)
    }
    x: r.x - pad
    y: r.y - pad
    width: r.width + pad * 2
    height: r.height + pad * 2
    radius: Tk.rounding.small
    color: Qt.alpha(root.theme.moduleAccent, 0.16)
    border.width: 2
    border.color: root.theme.moduleAccent
    opacity: root.keyMode && target ? 1 : 0
    visible: opacity > 0
    Behavior on opacity { Anim { type: "effects" } }
    Behavior on x { Anim { type: "fastSpatial" } }
    Behavior on width { Anim { type: "fastSpatial" } }
  }
}
