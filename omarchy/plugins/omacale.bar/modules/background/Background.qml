import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import "../.."

// Desktop widgets (single fixed fullscreen canvas with per-card input mask so
// drag-to-move and drag-to-resize have zero Wayland surface-feedback wiggle),
// desktop clock, and audio visualiser rendered on Hyprland's bottom layer.
Scope {
  id: root

  required property var screen
  property real barZone: 0
  property string barPos: "left"
  property real frameBorder: Tk.border
  readonly property var cfg: Config.o.background
  readonly property var monitor: Hyprland.monitorFor(screen)

  readonly property real zoneLeft: barPos === "left" ? barZone : frameBorder
  readonly property real zoneRight: barPos === "right" ? barZone : frameBorder
  readonly property real zoneTop: barPos === "top" ? barZone : frameBorder
  readonly property real zoneBottom: barPos === "bottom" ? barZone : frameBorder

  // ------------------------------------------------------------ clock
  readonly property int shadowPad: Tk.padding.extraLargeIncreased
  readonly property int clockMargin: Tk.padding.extraLargeIncreased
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
  readonly property bool widgetsAny: !!(wCfg.enabled && (wCfg.weather || wCfg.vitals || wCfg.screenTime || wCfg.todos !== false || wCfg.media || wCfg.calendar))
  readonly property int widgetsPad: Math.round(14 * Math.max(0.6, Math.min(1.55, wCfg.scale)))
  readonly property int widgetsMargin: 24
  readonly property int widgetsGap: 14
  readonly property real topSafeY: (root.barPos === "top" ? root.barExtra : 0) + root.widgetsMargin
  readonly property real leftSafeX: (root.barPos === "left" ? root.barExtra : 0) + root.widgetsMargin
  readonly property real rightSafeMax: root.screen.width - (root.barPos === "right" ? root.barExtra : 0) - root.widgetsMargin
  readonly property real bottomSafeMax: root.screen.height - (root.barPos === "bottom" ? root.barExtra : 0) - root.widgetsMargin

  // Persistent per-widget custom position/scale: { id: { x, y, scale } }
  property var widgetCustom: ({})
  property int layoutRev: 0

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
    next[id] = { x: Math.round(x), y: Math.round(y), scale: Math.round(sc * 1000) / 1000 }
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

  function hideWidget(id) {
    if (id === "weather") Config.o.background.widgets.weather = false
    else if (id === "vitals") Config.o.background.widgets.vitals = false
    else if (id === "screenTime") Config.o.background.widgets.screenTime = false
    else if (id === "todos") Config.o.background.widgets.todos = false
    else if (id === "media") Config.o.background.widgets.media = false
    else if (id === "calendar") Config.o.background.widgets.calendar = false
  }

  function widgetLabel(id) {
    if (id === "weather") return "Weather"
    if (id === "vitals") return "System Vitals"
    if (id === "screenTime") return "Screen Time"
    if (id === "todos") return "Larper Todos"
    if (id === "media") return "Music"
    if (id === "calendar") return "Calendar & Clock"
    return "Widget"
  }

  // Single-stack mode (keeps traditional compact corner window)
  LazyLoader {
    id: widgetsStackLoader
    active: root.widgetsStack && root.widgetsAny

    PanelWindow {
      id: stackWin
      readonly property string pos: root.wCfg.position
      readonly property bool atTop: pos.indexOf("top") === 0
      readonly property bool atBottom: pos.indexOf("bottom") === 0
      readonly property bool atLeft: pos.endsWith("left")
      readonly property bool atRight: pos.endsWith("right")

      screen: root.screen
      color: "transparent"
      exclusionMode: ExclusionMode.Ignore
      WlrLayershell.namespace: "omacale-widgets"
      WlrLayershell.layer: WlrLayer.Bottom
      WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
      mask: Region { item: stackItem }

      anchors { top: stackWin.atTop; bottom: stackWin.atBottom; left: stackWin.atLeft; right: stackWin.atRight }
      margins {
        top: root.widgetsMargin - root.widgetsPad + (root.barPos === "top" ? root.barExtra : 0)
        bottom: root.widgetsMargin - root.widgetsPad + (root.barPos === "bottom" ? root.barExtra : 0)
        left: root.widgetsMargin - root.widgetsPad + (root.barPos === "left" ? root.barExtra : 0)
        right: root.widgetsMargin - root.widgetsPad + (root.barPos === "right" ? root.barExtra : 0)
      }

      implicitWidth: Math.ceil(stackItem.implicitWidth) + root.widgetsPad * 2
      implicitHeight: Math.ceil(stackItem.implicitHeight) + root.widgetsPad * 2

      DesktopWidgets {
        id: stackItem
        section: "all"
        anchors.fill: parent
        anchors.margins: root.widgetsPad
      }
    }
  }

  // Fixed fullscreen canvas for balanced-corners mode:
  // Zero coordinate-frame feedback during drag or resize, pixel-accurate 1:1
  // tracking, smart snap guides, right-click menu, and HyprGlass contour blur.
  LazyLoader {
    id: widgetsCanvasLoader
    active: root.widgetsCorners && root.widgetsAny

    PanelWindow {
      id: canvasWin
      screen: root.screen
      color: "transparent"
      exclusionMode: ExclusionMode.Ignore
      WlrLayershell.namespace: "omacale-widgets"
      WlrLayershell.layer: WlrLayer.Bottom
      WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
      anchors { top: true; bottom: true; left: true; right: true }

      property string activeDragId: ""
      property real snapGuideX: -1
      property real snapGuideY: -1
      property bool menuOpen: false
      property string menuWidgetId: ""
      property real menuX: 0
      property real menuY: 0

      readonly property bool anyInteracting: activeDragId !== "" || menuOpen

      mask: Region {
        x: 0; y: 0
        width: canvasWin.anyInteracting ? canvasWin.width : 0
        height: canvasWin.anyInteracting ? canvasWin.height : 0
        regions: [
          Region { item: weatherNode },
          Region { item: vitalsNode },
          Region { item: screenTimeNode },
          Region { item: todosNode },
          Region { item: mediaNode },
          Region { item: calendarNode },
          Region { item: ctxMenu }
        ]
      }

      function openMenu(id, gx, gy) {
        menuWidgetId = id
        const mw = 196
        const mh = 186
        menuX = Math.max(8, Math.min(canvasWin.width - mw - 8, gx))
        menuY = Math.max(root.topSafeY - 8, Math.min(canvasWin.height - mh - 8, gy))
        menuOpen = true
      }

      function closeMenu() {
        menuOpen = false
      }

      // Click outside context menu closes it immediately
      MouseArea {
        visible: canvasWin.menuOpen
        anchors.fill: parent
        z: 90
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onPressed: canvasWin.closeMenu()
      }

      // Snap guides shown subtly ONLY while dragging a widget
      Rectangle {
        visible: canvasWin.snapGuideX >= 0
        z: 50
        x: Math.round(canvasWin.snapGuideX)
        y: root.topSafeY - 8
        width: 1
        height: canvasWin.height - root.topSafeY
        color: Qt.rgba(Colours.m3primary.r, Colours.m3primary.g, Colours.m3primary.b, 0.55)
      }
      Rectangle {
        visible: canvasWin.snapGuideY >= 0
        z: 50
        x: root.leftSafeX - 8
        y: Math.round(canvasWin.snapGuideY)
        width: canvasWin.width - root.leftSafeX
        height: 1
        color: Qt.rgba(Colours.m3primary.r, Colours.m3primary.g, Colours.m3primary.b, 0.55)
      }

      component DraggableWidget: Item {
        id: node
        required property string wid
        required property bool shown
        property real defaultX: 0
        property real defaultY: 0

        readonly property int rev: root.layoutRev
        readonly property var saved: (root.widgetCustom && root.widgetCustom[wid]) ? root.widgetCustom[wid] : null
        readonly property bool isCustomized: !!saved

        property bool dragging: false
        property bool resizing: false
        property real dragStartMouseX: 0
        property real dragStartMouseY: 0
        property real dragStartX: 0
        property real dragStartY: 0
        property real liveX: 0
        property real liveY: 0
        property real liveScale: 0
        property real resizeStartScale: 1.0
        property real resizeStartMouseX: 0
        property real resizeStartMouseY: 0

        readonly property real activeScale: resizing ? liveScale
          : (saved && typeof saved.scale === "number" && saved.scale > 0 ? saved.scale : 0)

        readonly property real minX: (root.barPos === "left" ? root.barExtra : 0) + 8
        readonly property real maxX: Math.max(minX, canvasWin.width - (root.barPos === "right" ? root.barExtra : 0) - 8 - width)
        readonly property real minY: (root.barPos === "top" ? root.barExtra : 0) + 8
        readonly property real maxY: Math.max(minY, canvasWin.height - (root.barPos === "bottom" ? root.barExtra : 0) - 8 - height)

        readonly property real baseX: saved && typeof saved.x === "number"
          ? Math.max(minX, Math.min(maxX, saved.x))
          : Math.max(minX, Math.min(maxX, defaultX))
        readonly property real baseY: saved && typeof saved.y === "number"
          ? Math.max(minY, Math.min(maxY, saved.y))
          : Math.max(minY, Math.min(maxY, defaultY))

        visible: shown
        x: dragging ? liveX : baseX
        y: dragging ? liveY : baseY
        width: shown ? Math.ceil(card.implicitWidth) : 0
        height: shown ? Math.ceil(card.implicitHeight) : 0
        z: (dragging || resizing) ? 40 : 10

        function computeSnap(rx, ry) {
          let sx = Math.max(minX, Math.min(maxX, rx))
          let sy = Math.max(minY, Math.min(maxY, ry))
          let gx = -1
          let gy = -1
          const thr = 8

          const xTargets = [
            { val: root.leftSafeX, guide: root.leftSafeX },
            { val: root.rightSafeMax - width, guide: root.rightSafeMax },
            { val: (canvasWin.width - width) / 2, guide: canvasWin.width / 2 }
          ]
          const yTargets = [
            { val: root.topSafeY, guide: root.topSafeY },
            { val: root.bottomSafeMax - height, guide: root.bottomSafeMax },
            { val: (canvasWin.height - height) / 2, guide: canvasWin.height / 2 }
          ]

          const siblings = [weatherNode, vitalsNode, screenTimeNode, todosNode, mediaNode, calendarNode]
          for (let i = 0; i < siblings.length; i++) {
            const s = siblings[i]
            if (s === node || !s.visible) continue
            xTargets.push({ val: s.x, guide: s.x })
            xTargets.push({ val: s.x + s.width - width, guide: s.x + s.width })
            yTargets.push({ val: s.y, guide: s.y })
            yTargets.push({ val: s.y + s.height - height, guide: s.y + s.height })
            // Neat gap-snap above/below sibling
            yTargets.push({ val: s.y + s.height + root.widgetsGap, guide: s.y + s.height + root.widgetsGap })
            yTargets.push({ val: s.y - height - root.widgetsGap, guide: s.y - height - root.widgetsGap })
          }

          let bestDx = thr
          for (let i = 0; i < xTargets.length; i++) {
            const d = Math.abs(sx - xTargets[i].val)
            if (d < bestDx) { bestDx = d; sx = xTargets[i].val; gx = xTargets[i].guide }
          }
          let bestDy = thr
          for (let i = 0; i < yTargets.length; i++) {
            const d = Math.abs(sy - yTargets[i].val)
            if (d < bestDy) { bestDy = d; sy = yTargets[i].val; gy = yTargets[i].guide }
          }
          canvasWin.snapGuideX = gx
          canvasWin.snapGuideY = gy
          return { x: sx, y: sy }
        }

        // Fixed-frame drag & right-click menu handler (sits beneath widget buttons)
        MouseArea {
          id: moveMa
          anchors.fill: parent
          hoverEnabled: true
          acceptedButtons: Qt.LeftButton | Qt.RightButton
          preventStealing: true
          cursorShape: node.dragging ? Qt.ClosedHandCursor : (containsMouse ? Qt.OpenHandCursor : Qt.ArrowCursor)
          onPressed: mouse => {
            if (mouse.button === Qt.RightButton) {
              const g = mapToItem(canvasWin.contentItem, mouse.x, mouse.y)
              canvasWin.openMenu(node.wid, g.x, g.y)
              return
            }
            if (canvasWin.menuOpen) canvasWin.closeMenu()
            const g = mapToItem(canvasWin.contentItem, mouse.x, mouse.y)
            node.dragStartMouseX = g.x
            node.dragStartMouseY = g.y
            node.dragStartX = node.baseX
            node.dragStartY = node.baseY
            node.liveX = node.baseX
            node.liveY = node.baseY
            node.dragging = true
            canvasWin.activeDragId = node.wid
          }
          onPositionChanged: mouse => {
            if (!node.dragging) return
            const g = mapToItem(canvasWin.contentItem, mouse.x, mouse.y)
            const rawX = node.dragStartX + (g.x - node.dragStartMouseX)
            const rawY = node.dragStartY + (g.y - node.dragStartMouseY)
            const snapped = (mouse.modifiers & Qt.ShiftModifier)
              ? { x: Math.max(node.minX, Math.min(node.maxX, rawX)), y: Math.max(node.minY, Math.min(node.maxY, rawY)) }
              : node.computeSnap(rawX, rawY)
            node.liveX = Math.round(snapped.x)
            node.liveY = Math.round(snapped.y)
          }
          onReleased: mouse => {
            if (!node.dragging) return
            const fx = node.liveX
            const fy = node.liveY
            const moved = Math.hypot(fx - node.dragStartX, fy - node.dragStartY)
            const fs = node.activeScale > 0 ? node.activeScale : root.wCfg.scale
            node.dragging = false
            canvasWin.activeDragId = ""
            canvasWin.snapGuideX = -1
            canvasWin.snapGuideY = -1
            if (moved >= 4) {
              root.setWidgetState(node.wid, fx, fy, fs)
            } else {
              card.handleTap()
            }
          }
          onCanceled: {
            node.dragging = false
            canvasWin.activeDragId = ""
            canvasWin.snapGuideX = -1
            canvasWin.snapGuideY = -1
          }
        }

        DesktopWidgets {
          id: card
          section: node.wid
          scaleOverride: node.activeScale
          anchors.fill: parent
        }

        // Subtle focus outline while actively dragging or resizing
        Rectangle {
          anchors.fill: parent
          radius: Math.round(18 * (node.activeScale > 0 ? node.activeScale : Math.max(0.60, Math.min(1.55, root.wCfg.scale))))
          color: "transparent"
          border.width: (node.dragging || node.resizing) ? 1.5 : 0
          border.color: Qt.rgba(Colours.m3primary.r, Colours.m3primary.g, Colours.m3primary.b, 0.72)
        }

        // Minimal hover-only bottom-right resize grip (zero wiggle, fixed canvas coords)
        Item {
          id: grip
          z: 30
          width: 20
          height: 20
          anchors.right: parent.right
          anchors.bottom: parent.bottom
          anchors.rightMargin: 2
          anchors.bottomMargin: 2
          opacity: (moveMa.containsMouse || gripMa.containsMouse || node.resizing) ? 0.85 : 0.0
          Behavior on opacity { Anim { type: "effects" } }

          Canvas {
            id: gripCanvas
            anchors.fill: parent
            onPaint: {
              const ctx = getContext("2d")
              ctx.reset()
              ctx.strokeStyle = Colours.light ? "rgba(0,0,0,0.55)" : "rgba(255,255,255,0.72)"
              ctx.lineWidth = 1.5
              ctx.lineCap = "round"
              ctx.beginPath()
              ctx.moveTo(7, 15); ctx.lineTo(15, 7)
              ctx.moveTo(11, 15); ctx.lineTo(15, 11)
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
            preventStealing: true
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            cursorShape: Qt.SizeFDiagCursor
            onPressed: mouse => {
              if (mouse.button === Qt.RightButton) {
                const g = mapToItem(canvasWin.contentItem, mouse.x, mouse.y)
                canvasWin.openMenu(node.wid, g.x, g.y)
                return
              }
              if (canvasWin.menuOpen) canvasWin.closeMenu()
              const g = mapToItem(canvasWin.contentItem, mouse.x, mouse.y)
              node.resizeStartMouseX = g.x
              node.resizeStartMouseY = g.y
              node.resizeStartScale = node.activeScale > 0 ? node.activeScale : Math.max(0.60, Math.min(1.55, root.wCfg.scale))
              node.liveScale = node.resizeStartScale
              node.resizing = true
              canvasWin.activeDragId = node.wid
            }
            onPositionChanged: mouse => {
              if (!node.resizing) return
              const g = mapToItem(canvasWin.contentItem, mouse.x, mouse.y)
              const dx = g.x - node.resizeStartMouseX
              const dy = g.y - node.resizeStartMouseY
              // Smooth, precise scaling based on diagonal drag distance
              const scaleDelta = (dx * 0.7 + dy * 0.3) / 260.0
              node.liveScale = Math.max(0.60, Math.min(1.55, node.resizeStartScale + scaleDelta))
            }
            onReleased: {
              if (!node.resizing) return
              const fs = node.liveScale
              node.resizing = false
              canvasWin.activeDragId = ""
              root.setWidgetState(node.wid, node.baseX, node.baseY, fs)
            }
            onCanceled: {
              node.resizing = false
              canvasWin.activeDragId = ""
            }
            onDoubleClicked: {
              node.resizing = false
              canvasWin.activeDragId = ""
              root.resetWidget(node.wid)
            }
          }
        }
      }

      DraggableWidget {
        id: weatherNode
        wid: "weather"
        shown: !!root.wCfg.weather
        defaultX: root.leftSafeX
        defaultY: root.topSafeY
      }

      DraggableWidget {
        id: vitalsNode
        wid: "vitals"
        shown: !!root.wCfg.vitals
        defaultX: root.leftSafeX
        defaultY: (weatherNode.shown ? weatherNode.defaultY + weatherNode.height + root.widgetsGap : root.topSafeY)
      }

      DraggableWidget {
        id: screenTimeNode
        wid: "screenTime"
        shown: !!root.wCfg.screenTime
        defaultX: root.rightSafeMax - width
        defaultY: root.topSafeY
      }

      DraggableWidget {
        id: todosNode
        wid: "todos"
        shown: root.wCfg.todos !== false
        defaultX: root.leftSafeX
        defaultY: (vitalsNode.shown
          ? vitalsNode.baseY + vitalsNode.height + root.widgetsGap
          : (weatherNode.shown
            ? weatherNode.baseY + weatherNode.height + root.widgetsGap
            : root.topSafeY))
      }

      DraggableWidget {
        id: mediaNode
        wid: "media"
        shown: !!root.wCfg.media
        defaultX: root.leftSafeX
        defaultY: root.bottomSafeMax - height
      }

      DraggableWidget {
        id: calendarNode
        wid: "calendar"
        shown: !!root.wCfg.calendar
        defaultX: root.rightSafeMax - width
        defaultY: root.bottomSafeMax - height
      }

      // ------------------------------------------------ right-click context menu
      Rectangle {
        id: ctxMenu
        visible: canvasWin.menuOpen
        z: 100
        x: Math.round(canvasWin.menuX)
        y: Math.round(canvasWin.menuY)
        width: 196
        height: menuCol.implicitHeight + 16
        radius: 14
        color: Colours.light
          ? Colours.mix(Colours.palette.m3surfaceContainerLowest, Colours.palette.m3surfaceContainerHigh, 0.14)
          : Qt.rgba(Colours.m3surfaceContainer.r, Colours.m3surfaceContainer.g, Colours.m3surfaceContainer.b, 0.94)
        border.width: 1
        border.color: Colours.light ? Qt.rgba(0, 0, 0, 0.14) : Qt.rgba(1, 1, 1, 0.16)

        ColumnLayout {
          id: menuCol
          anchors { left: parent.left; right: parent.right; top: parent.top; margins: 8 }
          spacing: 2

          MText {
            Layout.fillWidth: true
            Layout.leftMargin: 8
            Layout.bottomMargin: 2
            text: root.widgetLabel(canvasWin.menuWidgetId).toUpperCase()
            font.pointSize: Math.max(6, Math.round(7.2))
            font.letterSpacing: 1.3
            weight: Font.DemiBold
            color: Colours.m3onSurfaceVariant
          }

          Rectangle { Layout.fillWidth: true; height: 1; color: Qt.rgba(Colours.m3onSurface.r, Colours.m3onSurface.g, Colours.m3onSurface.b, 0.10) }

          component MenuRow: Rectangle {
            property string label: ""
            property string icon: ""
            property bool danger: false
            signal triggered()
            Layout.fillWidth: true
            implicitHeight: 28
            radius: 8
            color: rowMa.containsMouse ? Qt.alpha(danger ? Colours.m3error : Colours.m3primary, 0.14) : "transparent"

            RowLayout {
              anchors { fill: parent; leftMargin: 8; rightMargin: 8 }
              spacing: 8
              MIcon {
                text: icon
                size: 15
                color: danger ? Colours.m3error : Colours.m3onSurface
              }
              MText {
                Layout.fillWidth: true
                text: label
                font.pointSize: Tk.label.small + 0.5
                color: danger ? Colours.m3error : Colours.m3onSurface
              }
            }
            MouseArea {
              id: rowMa
              anchors.fill: parent
              hoverEnabled: true
              cursorShape: Qt.PointingHandCursor
              onClicked: {
                canvasWin.closeMenu()
                triggered()
              }
            }
          }

          MenuRow {
            icon: "restart_alt"
            label: "Back to default"
            onTriggered: root.resetWidget(canvasWin.menuWidgetId)
          }
          MenuRow {
            icon: "dashboard_customize"
            label: "Reset all widgets"
            onTriggered: root.resetAllWidgets()
          }

          // Compact size quick-picks
          RowLayout {
            Layout.fillWidth: true
            Layout.topMargin: 2
            Layout.bottomMargin: 2
            spacing: 4
            Repeater {
              model: [
                { label: "0.85×", val: 0.85 },
                { label: "1.0×", val: 1.0 },
                { label: "1.15×", val: 1.15 }
              ]
              delegate: Rectangle {
                required property var modelData
                Layout.fillWidth: true
                implicitHeight: 24
                radius: 7
                color: szMa.containsMouse ? Qt.alpha(Colours.m3primary, 0.18) : Qt.rgba(Colours.m3onSurface.r, Colours.m3onSurface.g, Colours.m3onSurface.b, 0.08)
                MText {
                  anchors.centerIn: parent
                  text: modelData.label
                  font.pointSize: Tk.label.small
                  color: Colours.m3onSurface
                }
                MouseArea {
                  id: szMa
                  anchors.fill: parent
                  hoverEnabled: true
                  cursorShape: Qt.PointingHandCursor
                  onClicked: {
                    const id = canvasWin.menuWidgetId
                    const nodes = { weather: weatherNode, vitals: vitalsNode, screenTime: screenTimeNode, todos: todosNode, media: mediaNode, calendar: calendarNode }
                    const n = nodes[id]
                    canvasWin.closeMenu()
                    if (n) root.setWidgetState(id, n.baseX, n.baseY, modelData.val)
                  }
                }
              }
            }
          }

          MenuRow {
            icon: "visibility_off"
            label: "Hide widget"
            danger: true
            onTriggered: root.hideWidget(canvasWin.menuWidgetId)
          }
        }
      }
    }
  }

  // ------------------------------------------------------- visualiser
  readonly property bool visWanted: {
    if (!cfg.visualiser.enabled) return false
    if (!cfg.visualiser.autoHide) return true
    const ws = monitor ? monitor.activeWorkspace : null
    const tl = ws && ws.toplevels ? ws.toplevels.values : []
    return tl.every(t => t.lastIpcObject && t.lastIpcObject.floating)
  }
  onVisWantedChanged: if (!visWanted) visLinger.restart()
  Timer { id: visLinger; interval: Tk.durations.defaultSpatial }
  readonly property bool visParked: !visWanted && !visLinger.running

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

      anchors { bottom: true; left: true; right: true }
      implicitHeight: root.visParked ? 1 : Math.ceil((root.screen.height - root.zoneTop - root.zoneBottom) * 0.4 + root.zoneBottom)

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
