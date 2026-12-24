import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import "../.."

// Caelestia modules/background/Background.qml, minus the wallpaper (Omarchy's
// background plugin draws that): the desktop clock and the audio visualiser,
// drawn on Hyprland's `bottom` layer, above the wallpaper and below windows.
//
// Caelestia puts both in one full-screen window, which costs a few full-screen
// buffers for its whole life. Here each is a window of its own, sized to what
// it draws: the clock is a card, and the visualiser is the bottom 40% of the
// screen while it shows and a 1px strip while it is auto-hidden. With both off
// (the default, as in Caelestia) nothing is created at all.
//
// Surfaces on one layer stack in the order they were created, and the clock
// belongs over the bars (Caelestia's behindClock). So the visualiser's surface
// is parked rather than destroyed when it hides, the clock is only created
// once the visualiser's window exists, and a visualiser switched on later has
// the clock re-created above it.
Scope {
  id: root

  required property var screen
  // The bar's exclusive zone, which the visualiser starts beside, and the edge
  // it is on.
  property real barZone: 0
  property string barPos: "left"
  property real frameBorder: Tk.border
  readonly property var cfg: Config.o.background
  readonly property var monitor: Hyprland.monitorFor(screen)

  // What each screen edge reserves: the frame's border, or the bar's zone.
  readonly property real zoneLeft: barPos === "left" ? barZone : frameBorder
  readonly property real zoneRight: barPos === "right" ? barZone : frameBorder
  readonly property real zoneTop: barPos === "top" ? barZone : frameBorder
  readonly property real zoneBottom: barPos === "bottom" ? barZone : frameBorder

  // ------------------------------------------------------------ clock
  // Room around the card for the drop shadow to spread into.
  readonly property int shadowPad: Tk.padding.extraLargeIncreased
  // Caelestia's clockLoader margins, measured from the screen edges.
  readonly property int clockMargin: Tk.padding.extraLargeIncreased
  // The bar's own breadth, kept clear on its edge whether or not it is shown.
  readonly property int barExtra: Tk.barInner + Math.max(Tk.padding.small, Tk.border)

  property bool restacking: false
  function restackClock() {
    if (!clockLoader.item) return
    restacking = true
    Qt.callLater(() => restacking = false)
  }

  LazyLoader {
    id: clockLoader
    active: root.cfg.desktopClock.enabled && !root.restacking && (!root.cfg.visualiser.enabled || visLoader.item !== null)

    PanelWindow {
      id: clockWin

      readonly property string pos: root.cfg.desktopClock.position
      readonly property bool atTop: pos.indexOf("top") === 0
      readonly property bool atBottom: pos.indexOf("bottom") === 0
      readonly property bool atLeft: pos.endsWith("left")
      readonly property bool atRight: pos.endsWith("right")

      screen: root.screen
      color: "transparent"
      exclusionMode: ExclusionMode.Ignore
      WlrLayershell.namespace: "omacale-clock"
      WlrLayershell.layer: WlrLayer.Bottom
      WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
      mask: Region {}

      // An axis left unanchored centres the window on it, which is
      // Caelestia's *-center / middle-* placement.
      anchors { top: clockWin.atTop; bottom: clockWin.atBottom; left: clockWin.atLeft; right: clockWin.atRight }
      margins {
        top: root.clockMargin - root.shadowPad + (root.barPos === "top" ? root.barExtra : 0)
        bottom: root.clockMargin - root.shadowPad + (root.barPos === "bottom" ? root.barExtra : 0)
        left: root.clockMargin - root.shadowPad + (root.barPos === "left" ? root.barExtra : 0)
        right: root.clockMargin - root.shadowPad + (root.barPos === "right" ? root.barExtra : 0)
      }

      implicitWidth: Math.ceil(clockItem.implicitWidth) + root.shadowPad * 2
      implicitHeight: Math.ceil(clockItem.implicitHeight) + root.shadowPad * 2

      DesktopClock {
        id: clockItem
        anchors.fill: parent
        anchors.margins: root.shadowPad
      }
    }
  }

  // ------------------------------------------------------------ widgets
  readonly property var wCfg: root.cfg.widgets
  readonly property bool widgetsCorners: wCfg.enabled && (wCfg.layout || "corners") === "corners"
  readonly property bool widgetsStack: wCfg.enabled && wCfg.layout === "stack"
  readonly property bool widgetsAny: !!(wCfg.enabled && (wCfg.weather || wCfg.vitals || wCfg.screenTime || wCfg.media || wCfg.calendar))
  readonly property int widgetsPad: Math.round(14 * Math.max(0.65, Math.min(1.5, wCfg.scale)))
  readonly property int widgetsMargin: 24
  readonly property int widgetsGap: 14
  readonly property real topSafeY: (root.barPos === "top" ? root.barExtra : 0) + root.widgetsMargin
  readonly property real leftSafeX: (root.barPos === "left" ? root.barExtra : 0) + root.widgetsMargin
  readonly property real rightSafeMax: root.screen.width - (root.barPos === "right" ? root.barExtra : 0) - root.widgetsMargin
  readonly property real bottomSafeMax: root.screen.height - (root.barPos === "bottom" ? root.barExtra : 0) - root.widgetsMargin

  // Persistent per-widget custom position/scale: { id: { x, y, scale } }
  property var widgetCustom: ({})
  property int layoutRev: 0
  property real weatherActualH: Math.round(156 * Math.max(0.65, Math.min(1.5, wCfg.scale)))

  readonly property string widgetLayoutPath: Quickshell.env("HOME") + "/.config/omacale/widget-layout.json"
  FileView {
    id: widgetLayoutFile
    path: root.widgetLayoutPath
    watchChanges: false
    printErrors: false
    onLoaded: {
      try {
        const parsed = JSON.parse(text() || "{}")
        if (parsed && typeof parsed === "object") {
          root.widgetCustom = parsed
          root.layoutRev += 1
        }
      } catch (e) {}
    }
  }

  function saveWidgetLayout(nextObj) {
    root.widgetCustom = nextObj
    root.layoutRev += 1
    try {
      widgetLayoutFile.setText(JSON.stringify(nextObj, null, 2) + "\n")
    } catch (e) {}
  }

  function setWidgetState(id, x, y, sc) {
    const next = Object.assign({}, root.widgetCustom)
    next[id] = { x: Math.round(x), y: Math.round(y), scale: Math.round(sc * 100) / 100 }
    saveWidgetLayout(next)
  }

  function resetWidget(id) {
    const next = Object.assign({}, root.widgetCustom)
    delete next[id]
    saveWidgetLayout(next)
  }

  function resetAllWidgets() {
    saveWidgetLayout({})
  }

  IpcHandler {
    target: "omacale.widgets"
    function resetLayout(): void { root.resetAllWidgets() }
    function resetWidget(id: string): void { root.resetWidget(id) }
    function layoutJson(): string { return JSON.stringify(root.widgetCustom, null, 2) }
  }

  component WidgetWindow: PanelWindow {
    id: wWin
    required property string pos
    required property string section
    required property string layerNamespace
    property bool draggable: false
    property real defaultX: -1
    property real defaultY: -1
    readonly property int rev: root.layoutRev
    readonly property var saved: (draggable && root.widgetCustom && root.widgetCustom[section]) ? root.widgetCustom[section] : null
    readonly property int cardPad: root.widgetsPad

    property bool dragging: false
    property bool resizing: false
    property real dragX: 0
    property real dragY: 0
    property real liveScale: 0
    property real pressWinX: 0
    property real pressWinY: 0
    property real resizeStartScale: 1.0
    property real resizeStartX: 0
    property real resizeStartY: 0

    readonly property real cardW: Math.ceil(wItem.implicitWidth)
    readonly property real cardH: Math.ceil(wItem.implicitHeight)
    readonly property real activeScale: (resizing || liveScale > 0) ? liveScale
      : (saved && saved.scale > 0 ? saved.scale : 0)

    readonly property real minX: (root.barPos === "left" ? root.barExtra : 0) + 8
    readonly property real maxX: Math.max(minX, root.screen.width - (root.barPos === "right" ? root.barExtra : 0) - 8 - cardW)
    readonly property real minY: (root.barPos === "top" ? root.barExtra : 0) + 8
    readonly property real maxY: Math.max(minY, root.screen.height - (root.barPos === "bottom" ? root.barExtra : 0) - 8 - cardH)

    function clampX(v) {
      let cx = Math.max(minX, Math.min(maxX, v))
      if (Math.abs(cx - root.leftSafeX) < 10) cx = root.leftSafeX
      const rightSnap = root.rightSafeMax - cardW
      if (Math.abs(cx - rightSnap) < 10) cx = rightSnap
      return cx
    }
    function clampY(v) {
      let cy = Math.max(minY, Math.min(maxY, v))
      if (Math.abs(cy - root.topSafeY) < 10) cy = root.topSafeY
      const botSnap = root.bottomSafeMax - cardH
      if (Math.abs(cy - botSnap) < 10) cy = botSnap
      return cy
    }

    readonly property real basePosX: saved && typeof saved.x === "number" ? clampX(saved.x)
      : (defaultX >= 0 ? clampX(defaultX) : root.leftSafeX)
    readonly property real basePosY: saved && typeof saved.y === "number" ? clampY(saved.y)
      : (defaultY >= 0 ? clampY(defaultY) : root.topSafeY)

    readonly property bool atTop: !draggable && pos.indexOf("top") === 0
    readonly property bool atBottom: !draggable && pos.indexOf("bottom") === 0
    readonly property bool atLeft: draggable || pos.endsWith("left")
    readonly property bool atRight: !draggable && pos.endsWith("right")

    screen: root.screen
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: layerNamespace
    WlrLayershell.layer: WlrLayer.Bottom
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    mask: Region { item: wItem }

    anchors {
      top: wWin.draggable ? true : wWin.atTop
      bottom: wWin.atBottom
      left: wWin.atLeft
      right: wWin.atRight
    }
    margins {
      top: wWin.draggable
        ? Math.round((wWin.dragging ? wWin.dragY : wWin.basePosY) - wWin.cardPad)
        : root.widgetsMargin - root.widgetsPad + (root.barPos === "top" ? root.barExtra : 0)
      bottom: wWin.draggable ? 0 : root.widgetsMargin - root.widgetsPad + (root.barPos === "bottom" ? root.barExtra : 0)
      left: wWin.draggable
        ? Math.round((wWin.dragging ? wWin.dragX : wWin.basePosX) - wWin.cardPad)
        : root.widgetsMargin - root.widgetsPad + (root.barPos === "left" ? root.barExtra : 0)
      right: wWin.draggable ? 0 : root.widgetsMargin - root.widgetsPad + (root.barPos === "right" ? root.barExtra : 0)
    }

    implicitWidth: Math.ceil(wItem.implicitWidth) + wWin.cardPad * 2
    implicitHeight: Math.ceil(wItem.implicitHeight) + wWin.cardPad * 2

    onCardHChanged: {
      if (section === "weather" && cardH > 40) root.weatherActualH = cardH
    }

    // Background drag surface (sits behind interactive buttons inside DesktopWidgets)
    MouseArea {
      id: dragArea
      visible: wWin.draggable
      anchors.fill: wItem
      acceptedButtons: Qt.LeftButton
      hoverEnabled: true
      cursorShape: wWin.dragging ? Qt.ClosedHandCursor : (containsMouse ? Qt.OpenHandCursor : Qt.ArrowCursor)
      onPressed: mouse => {
        wWin.dragging = true
        wWin.dragX = wWin.basePosX
        wWin.dragY = wWin.basePosY
        wWin.pressWinX = mouse.x
        wWin.pressWinY = mouse.y
      }
      onPositionChanged: mouse => {
        if (!wWin.dragging) return
        const dx = mouse.x - wWin.pressWinX
        const dy = mouse.y - wWin.pressWinY
        if (Math.abs(dx) < 1 && Math.abs(dy) < 1) return
        wWin.dragX = wWin.clampX(wWin.dragX + dx)
        wWin.dragY = wWin.clampY(wWin.dragY + dy)
      }
      onReleased: {
        if (!wWin.dragging) return
        const fx = wWin.dragX
        const fy = wWin.dragY
        const fs = wWin.activeScale > 0 ? wWin.activeScale : root.wCfg.scale
        wWin.dragging = false
        root.setWidgetState(wWin.section, fx, fy, fs)
      }
      onCanceled: wWin.dragging = false
    }

    DesktopWidgets {
      id: wItem
      section: wWin.section
      scaleOverride: wWin.activeScale
      anchors.fill: parent
      anchors.margins: wWin.cardPad
    }

    // Minimal hover-only bottom-right resize grip (double-click resets widget)
    Item {
      id: resizeGrip
      visible: wWin.draggable
      z: 20
      width: 18
      height: 18
      anchors.right: wItem.right
      anchors.bottom: wItem.bottom
      anchors.rightMargin: 3
      anchors.bottomMargin: 3
      opacity: (dragArea.containsMouse || gripMa.containsMouse || wWin.resizing) ? 0.78 : 0.0
      Behavior on opacity { Anim { type: "effects" } }

      Canvas {
        id: gripCanvas
        anchors.fill: parent
        onPaint: {
          const ctx = getContext("2d")
          ctx.reset()
          ctx.strokeStyle = Colours.light ? "rgba(0,0,0,0.55)" : "rgba(255,255,255,0.65)"
          ctx.lineWidth = 1.4
          ctx.lineCap = "round"
          ctx.beginPath()
          ctx.moveTo(6, 14); ctx.lineTo(14, 6)
          ctx.moveTo(10, 14); ctx.lineTo(14, 10)
          ctx.stroke()
        }
        Connections {
          target: Colours
          function onLightChanged() { gripCanvas.requestPaint() }
        }
      }

      MouseArea {
        id: gripMa
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.SizeFDiagCursor
        onPressed: mouse => {
          wWin.resizing = true
          wWin.resizeStartScale = wWin.activeScale > 0 ? wWin.activeScale : Math.max(0.65, Math.min(1.5, root.wCfg.scale))
          wWin.resizeStartX = mouse.x + resizeGrip.x
          wWin.resizeStartY = mouse.y + resizeGrip.y
          wWin.liveScale = wWin.resizeStartScale
        }
        onPositionChanged: mouse => {
          if (!wWin.resizing) return
          const curX = mouse.x + resizeGrip.x
          const curY = mouse.y + resizeGrip.y
          const delta = ((curX - wWin.resizeStartX) + (curY - wWin.resizeStartY)) * 0.5
          wWin.liveScale = Math.max(0.65, Math.min(1.45, wWin.resizeStartScale + delta / 220.0))
        }
        onReleased: {
          if (!wWin.resizing) return
          const fs = wWin.liveScale
          wWin.resizing = false
          wWin.liveScale = 0
          root.setWidgetState(wWin.section, wWin.basePosX, wWin.basePosY, fs)
        }
        onCanceled: {
          wWin.resizing = false
          wWin.liveScale = 0
        }
        onDoubleClicked: {
          wWin.resizing = false
          wWin.liveScale = 0
          root.resetWidget(wWin.section)
        }
      }
    }
  }

  // Single-stack mode (uses configured corner position)
  LazyLoader {
    id: widgetsStackLoader
    active: root.widgetsStack && root.widgetsAny

    WidgetWindow {
      pos: root.wCfg.position
      section: "all"
      layerNamespace: "omacale-widgets"
      draggable: false
    }
  }

  // Improved balanced-corners mode: 5 independent draggable & resizable cards
  LazyLoader {
    id: weatherWidgetLoader
    active: root.widgetsCorners && root.wCfg.weather

    WidgetWindow {
      pos: "top-left"
      section: "weather"
      layerNamespace: "omacale-widgets-weather"
      draggable: true
      defaultX: root.leftSafeX
      defaultY: root.topSafeY
    }
  }

  LazyLoader {
    id: vitalsWidgetLoader
    active: root.widgetsCorners && root.wCfg.vitals

    WidgetWindow {
      pos: "top-left"
      section: "vitals"
      layerNamespace: "omacale-widgets-vitals"
      draggable: true
      defaultX: root.leftSafeX
      defaultY: root.topSafeY + root.weatherActualH + root.widgetsGap
    }
  }

  LazyLoader {
    id: screenTimeWidgetLoader
    active: root.widgetsCorners && root.wCfg.screenTime

    WidgetWindow {
      pos: "top-right"
      section: "screenTime"
      layerNamespace: "omacale-widgets-screentime"
      draggable: true
      defaultX: root.rightSafeMax - cardW
      defaultY: root.topSafeY
    }
  }

  LazyLoader {
    id: mediaWidgetLoader
    active: root.widgetsCorners && root.wCfg.media

    WidgetWindow {
      pos: "bottom-left"
      section: "media"
      layerNamespace: "omacale-widgets-media"
      draggable: true
      defaultX: root.leftSafeX
      defaultY: root.bottomSafeMax - cardH
    }
  }

  LazyLoader {
    id: calendarWidgetLoader
    active: root.widgetsCorners && root.wCfg.calendar

    WidgetWindow {
      pos: "bottom-right"
      section: "calendar"
      layerNamespace: "omacale-widgets-calendar"
      draggable: true
      defaultX: root.rightSafeMax - cardW
      defaultY: root.bottomSafeMax - cardH
    }
  }

  // ------------------------------------------------------- visualiser
  // Caelestia Visualiser.shouldBeActive: with auto-hide, only while every
  // window on the monitor's workspace floats (an empty one included).
  readonly property bool visWanted: {
    if (!cfg.visualiser.enabled) return false
    if (!cfg.visualiser.autoHide) return true
    const ws = monitor ? monitor.activeWorkspace : null
    const tl = ws && ws.toplevels ? ws.toplevels.values : []
    return tl.every(t => t.lastIpcObject && t.lastIpcObject.floating)
  }
  // Kept full size through the slide-out, then parked.
  onVisWantedChanged: if (!visWanted) visLinger.restart()
  Timer { id: visLinger; interval: Tk.durations.defaultSpatial }
  readonly property bool visParked: !visWanted && !visLinger.running

  // `floating` lives in lastIpcObject, which Quickshell only refreshes on request.
  readonly property bool tracksFloating: cfg.visualiser.enabled && cfg.visualiser.autoHide
  onTracksFloatingChanged: if (tracksFloating) Hyprland.refreshToplevels()
  Component.onCompleted: if (tracksFloating) Hyprland.refreshToplevels()
  Connections {
    target: Hyprland
    enabled: root.tracksFloating
    function onRawEvent(e) {
      if (["changefloatingmode", "openwindow", "closewindow", "movewindow"].indexOf(e.name) >= 0) Hyprland.refreshToplevels()
    }
  }

  LazyLoader {
    id: visLoader
    active: root.cfg.visualiser.enabled

    PanelWindow {
      id: visWin

      screen: root.screen
      color: "transparent"
      exclusionMode: ExclusionMode.Ignore
      WlrLayershell.namespace: "omacale-visualiser"
      WlrLayershell.layer: WlrLayer.Bottom
      WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
      mask: Region {}

      // Caelestia's bars fill the screen inside the border and rise at most
      // 40% of that, so only the bottom of the screen is ever drawn on.
      anchors { bottom: true; left: true; right: true }
      implicitHeight: root.visParked ? 1 : Math.ceil((root.screen.height - root.zoneTop - root.zoneBottom) * 0.4 + root.zoneBottom)

      // Created hidden, so it slides in like Caelestia's does.
      property bool entered: false
      Component.onCompleted: {
        entered = true
        root.restackClock()
      }

      Visualiser {
        visible: !root.visParked
        anchors.fill: parent
        screenHeight: root.screen.height
        innerHeight: root.screen.height - root.zoneTop - root.zoneBottom
        zoneLeft: root.zoneLeft
        zoneRight: root.zoneRight
        zoneBottom: root.zoneBottom
        shown: visWin.entered && root.visWanted
      }
    }
  }
}
