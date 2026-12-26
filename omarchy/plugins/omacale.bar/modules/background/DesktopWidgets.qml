import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower
import "../.."

// Cohesive, low-clutter desktop widget constellation rendered on Hyprland's
// bottom layer above the wallpaper and below windows.
//
// All colors derive live from `Colours` so switching any Omarchy theme or
// Omacale Material/Omarchy palette instantly rethemes every card, arc, hairline,
// and label.
Item {
  id: root

  property string section: "all" // all | weather | vitals | screenTime | todos | media | calendar | tl | tr | bl | br
  property real scaleOverride: 0
  readonly property var cfg: Config.o.background.widgets
  readonly property real wScale: Math.max(0.60, Math.min(1.55, scaleOverride > 0 ? scaleOverride : cfg.scale))
  readonly property int cardWidth: Math.round(264 * wScale)

  // Invoked by Background.qml on a clean short click (< 4px drag) so full-card
  // TapHandlers never steal pointer drags.
  function handleTap() {
    if (section === "weather") {
      if (!Sys.weatherProbe.running) Sys.weatherProbe.running = true
    } else if (section === "screenTime") {
      screenTimeFile.reload()
    } else if (section === "todos") {
      root.refreshTodos()
    } else if (section === "calendar" && calOffset !== 0) {
      calOffset = 0
    }
  }

  readonly property bool wantWeather: !!cfg.weather && (section === "all" || section === "tl" || section === "weather")
  readonly property bool wantVitals: !!cfg.vitals && (section === "all" || section === "tl" || section === "vitals")
  readonly property bool wantScreenTime: !!cfg.screenTime && (section === "all" || section === "tr" || section === "screenTime")
  readonly property bool wantTodos: (cfg.todos !== false) && (section === "all" || section === "tr" || section === "todos")
  readonly property bool wantMedia: !!cfg.media && (section === "all" || section === "bl" || section === "media")
  readonly property bool wantCalendar: !!cfg.calendar && (section === "all" || section === "br" || section === "calendar")

  // Contrast-safe ink roles tuned for both light parchment themes and dark themes.
  readonly property color ink: Colours.light
    ? Colours.mix(Colours.m3onSurface, Colours.m3primary, 0.08)
    : Colours.m3onSurface
  readonly property color inkMuted: Colours.light
    ? Colours.mix(Colours.m3onSurfaceVariant, Colours.m3onSurface, 0.25)
    : Colours.m3onSurfaceVariant
  readonly property color accent: Colours.light
    ? Colours.mix(Colours.m3primary, Colours.m3onSurface, 0.42)
    : Colours.m3primary
  readonly property color accentAlt: Colours.light
    ? Colours.mix(Colours.m3secondary, Colours.m3onSurface, 0.25)
    : Colours.m3secondary
  readonly property color accentWarm: Colours.light
    ? Colours.mix(Colours.m3tertiary, Colours.m3onSurface, 0.35)
    : Colours.m3tertiary
  readonly property color hairline: Qt.rgba(
    ink.r, ink.g, ink.b,
    Colours.light ? 0.14 : 0.16
  )
  readonly property color trackColor: Qt.rgba(
    ink.r, ink.g, ink.b, Colours.light ? 0.14 : 0.16
  )

  // Only poll /proc when this instance actually shows the vitals card.
  property bool _resHeld: false
  function syncResourcesWanted() {
    const want = root.wantVitals
    if (want && !_resHeld) {
      Sys.resourcesWanted += 1
      _resHeld = true
    } else if (!want && _resHeld) {
      Sys.resourcesWanted = Math.max(0, Sys.resourcesWanted - 1)
      _resHeld = false
    }
  }
  Component.onCompleted: {
    syncResourcesWanted()
    if (root.wantScreenTime) screenTimeFile.reload()
    if (root.wantTodos) root.refreshTodos()
  }
  Component.onDestruction: {
    if (_resHeld) {
      Sys.resourcesWanted = Math.max(0, Sys.resourcesWanted - 1)
      _resHeld = false
    }
  }
  onWantVitalsChanged: syncResourcesWanted()
  onWantScreenTimeChanged: if (root.wantScreenTime) screenTimeFile.reload()
  onWantTodosChanged: if (root.wantTodos) root.refreshTodos()

  // Expose interactive battery vs disk fallback for desktop machines.
  readonly property var batDev: UPower.displayDevice
  readonly property bool hasBattery: !!(batDev && batDev.isLaptopBattery)
  readonly property bool batCharging: hasBattery && [
    UPowerDeviceState.Charging,
    UPowerDeviceState.FullyCharged,
    UPowerDeviceState.PendingCharge
  ].indexOf(batDev.state) >= 0

  // Short readable uptime (e.g. "2h 14m" instead of "2 hours, 14 minutes").
  readonly property string shortUptime: {
    const raw = String(Sys.uptime || "").trim()
    if (!raw) return "--"
    return raw
      .replace(/\s*days?/g, "d")
      .replace(/\s*hours?/g, "h")
      .replace(/\s*minutes?/g, "m")
      .replace(/\s*seconds?/g, "s")
      .replace(/,\s*/g, " ")
  }

  function dayAbbrev(isoDate) {
    if (!isoDate) return ""
    const parts = String(isoDate).split("-")
    if (parts.length !== 3) return ""
    const d = new Date(Number(parts[0]), Number(parts[1]) - 1, Number(parts[2]))
    return Qt.formatDate(d, "ddd").toUpperCase()
  }

  // ------------------------------------------------------- Screen time data
  property double stTodayTotal: 0
  property var stTopApps: []
  property var stWeekBars: []
  property double stWeekAvg: 0

  function _pad2(n) {
    const v = Math.floor(n)
    return v < 10 ? "0" + v : String(v)
  }

  function todayKey() {
    const d = new Date()
    return d.getFullYear() + "-" + _pad2(d.getMonth() + 1) + "-" + _pad2(d.getDate())
  }

  function fmtDuration(ms) {
    const val = Math.max(0, Math.round(Number(ms) || 0))
    if (val <= 0) return "0m"
    if (val < 60000) return "<1m"
    const mins = Math.round(val / 60000)
    if (mins < 60) return mins + "m"
    const h = Math.floor(mins / 60)
    const m = mins % 60
    return m === 0 ? h + "h" : h + "h " + m + "m"
  }

  function fmtCompactDuration(ms) {
    const val = Math.max(0, Math.round(Number(ms) || 0))
    if (val <= 0) return "0m"
    if (val < 3600000) return Math.max(1, Math.round(val / 60000)) + "m"
    const hrs = val / 3600000
    return (hrs >= 10 ? Math.round(hrs) : hrs.toFixed(1).replace(/\.0$/, "")) + "h"
  }

  function prettyApp(appId) {
    const raw = String(appId || "").trim()
    if (!raw) return "App"
    const lower = raw.toLowerCase()
    const aliases = {
      "zen": "Zen", "zen-bin": "Zen", "zen_browser": "Zen",
      "firefox": "Firefox", "chromium": "Chromium", "librewolf": "LibreWolf",
      "spotify": "Spotify", "nvim": "Neovim", "fish": "Fish", "bash": "Bash",
      "yazi": "Yazi", "codex": "Codex", "mpv": "mpv", "kitty": "Kitty",
      "foot": "Foot", "alacritty": "Alacritty", "ghostty": "Ghostty",
      "messagesending": "Msg", "onlyoffice": "Office", "desktopeditors": "Office"
    }
    if (aliases[lower]) return aliases[lower]
    // Chrome PWA: chrome-web.whatsapp.com__-Default -> WhatsApp
    if (lower.startsWith("chrome-")) {
      const m = raw.match(/^chrome-(?:web\.)?([^._]+)/i)
      if (m && m[1]) {
        const host = m[1].toLowerCase()
        if (host === "whatsapp") return "WhatsApp"
        return host.charAt(0).toUpperCase() + host.slice(1)
      }
    }
    // Reverse-DNS id: com.t3tools.T3Code -> T3Code
    const seg = raw.indexOf(".") >= 0 ? raw.split(".").pop() : raw
    const cleaned = seg.replace(/^custom[-_]/i, "").replace(/[-_]+/g, " ").trim()
    if (!cleaned) return raw
    return cleaned.charAt(0).toUpperCase() + cleaned.slice(1)
  }

  function parseScreenTime(text) {
    if (!text) return
    let parsed
    try {
      parsed = JSON.parse(text)
    } catch (e) {
      return
    }
    const days = parsed && typeof parsed.days === "object" && parsed.days ? parsed.days : parsed
    if (!days || typeof days !== "object") return

    const today = todayKey()
    const todayEntry = days[today]
    const total = todayEntry && Number(todayEntry.total) > 0 ? Number(todayEntry.total) : 0
    root.stTodayTotal = total

    const appsObj = todayEntry && todayEntry.apps && typeof todayEntry.apps === "object" ? todayEntry.apps : {}
    const entries = Object.keys(appsObj)
      .map(k => ({ key: k, name: prettyApp(k), ms: Math.max(0, Number(appsObj[k]) || 0) }))
      .filter(e => e.ms > 0)
      .sort((a, b) => b.ms - a.ms)

    const top = []
    for (let i = 0; i < Math.min(3, entries.length); i++) {
      const e = entries[i]
      top.push({
        name: e.name,
        ms: e.ms,
        ratio: total > 0 ? e.ms / total : 0
      })
    }
    root.stTopApps = top

    // Build 7-day trend ending today
    const now = new Date()
    const weekRaw = []
    let maxTotal = 1
    let sum = 0
    let count = 0
    for (let offset = 6; offset >= 0; offset--) {
      const d = new Date(now.getFullYear(), now.getMonth(), now.getDate() - offset)
      const k = d.getFullYear() + "-" + _pad2(d.getMonth() + 1) + "-" + _pad2(d.getDate())
      const t = days[k] && Number(days[k].total) > 0 ? Number(days[k].total) : 0
      if (t > maxTotal) maxTotal = t
      if (t > 0) { sum += t; count += 1 }
      weekRaw.push({ key: k, total: t, isToday: offset === 0 })
    }
    root.stWeekAvg = count > 0 ? sum / count : 0
    root.stWeekBars = weekRaw.map(b => ({
      key: b.key,
      total: b.total,
      isToday: b.isToday,
      ratio: b.total > 0 ? Math.max(0.14, b.total / maxTotal) : 0.08
    }))
  }

  FileView {
    id: screenTimeFile
    path: root.wantScreenTime ? (Quickshell.env("HOME") + "/.config/omarchy/screen-time/history.json") : ""
    watchChanges: root.wantScreenTime
    printErrors: false
    onFileChanged: if (root.wantScreenTime) reload()
    onLoaded: root.parseScreenTime(text())
  }

  Timer {
    interval: 60000
    running: root.wantScreenTime
    repeat: true
    onTriggered: screenTimeFile.reload()
  }

  // ------------------------------------------------------- Larper todos data
  property bool todosOk: false
  property int todosActiveCount: 0
  property int todosOverdueCount: 0
  property int todosTodayCount: 0
  property int todosDoneToday: 0
  property int todosRemaining: 0
  property var todosItems: []
  property var todosPendingDone: ({})
  readonly property string todosBin: Quickshell.env("HOME") + "/.local/bin/omarchy-larper-todos"

  function refreshTodos() {
    if (!root.wantTodos || todosProc.running) return
    todosProc.command = [root.todosBin, "--limit", "5"]
    todosProc.running = true
  }

  function completeTodo(taskId) {
    const idNum = Number(taskId)
    if (!(idNum > 0) || todosCompleteProc.running) return
    const next = Object.assign({}, root.todosPendingDone)
    next[idNum] = true
    root.todosPendingDone = next
    todosCompleteProc.command = [root.todosBin, "--complete", String(idNum), "--limit", "5"]
    todosCompleteProc.running = true
  }

  function focusLarper() {
    Sys.run("hyprctl dispatch 'o.workspaces.focus(4)' >/dev/null 2>&1 || hyprctl dispatch workspace 4")
  }

  function parseTodos(raw) {
    if (!raw || !String(raw).trim()) return
    let data
    try {
      data = JSON.parse(String(raw))
    } catch (e) {
      return
    }
    if (!data || typeof data !== "object") return
    root.todosOk = !!data.ok
    root.todosActiveCount = Math.max(0, Number(data.active_count) || 0)
    root.todosOverdueCount = Math.max(0, Number(data.overdue_count) || 0)
    root.todosTodayCount = Math.max(0, Number(data.today_count) || 0)
    root.todosDoneToday = Math.max(0, Number(data.done_today) || 0)
    root.todosRemaining = Math.max(0, Number(data.remaining) || 0)
    root.todosItems = Array.isArray(data.tasks) ? data.tasks : []
    root.todosPendingDone = ({})
  }

  Process {
    id: todosProc
    stdout: StdioCollector {
      onStreamFinished: root.parseTodos(text)
    }
  }

  Process {
    id: todosCompleteProc
    stdout: StdioCollector {
      onStreamFinished: root.parseTodos(text)
    }
    onExited: (code) => {
      if (code !== 0) {
        root.todosPendingDone = ({})
        root.refreshTodos()
      }
    }
  }

  Timer {
    interval: 15000
    running: root.wantTodos
    repeat: true
    onTriggered: root.refreshTodos()
  }

  // Active MPRIS player (card stays visible with a calm idle state when empty).
  readonly property var player: Sys.player
  readonly property bool showMediaCard: root.wantMedia
  readonly property bool mediaPlaying: !!(player && player.isPlaying)

  Timer {
    interval: 1000
    running: root.showMediaCard && root.mediaPlaying
    repeat: true
    onTriggered: if (root.player) root.player.positionChanged()
  }

  // ------------------------------------------------------- Calendar & clock
  property date nowDate: new Date()
  property int calOffset: 0 // month offset relative to today
  readonly property bool use24h: !!Config.o.general.clock24

  Timer {
    interval: 15000
    running: root.wantCalendar
    repeat: true
    triggeredOnStart: true
    onTriggered: root.nowDate = new Date()
  }

  readonly property date viewMonthDate: new Date(nowDate.getFullYear(), nowDate.getMonth() + calOffset, 1)
  readonly property string calMonthLabel: Qt.formatDate(viewMonthDate, "MMMM yyyy")
  readonly property var calCells: {
    const year = viewMonthDate.getFullYear()
    const month = viewMonthDate.getMonth()
    const first = new Date(year, month, 1)
    // Monday-first offset: JS Sunday=0 -> 6, Monday=1 -> 0
    const lead = (first.getDay() + 6) % 7
    const daysInMonth = new Date(year, month + 1, 0).getDate()
    const daysInPrev = new Date(year, month, 0).getDate()
    const tY = nowDate.getFullYear()
    const tM = nowDate.getMonth()
    const tD = nowDate.getDate()

    const total = Math.ceil((lead + daysInMonth) / 7) * 7
    const out = []
    for (let i = 0; i < total; i++) {
      let dayNum = 0
      let inMonth = true
      let isToday = false
      if (i < lead) {
        dayNum = daysInPrev - lead + 1 + i
        inMonth = false
      } else if (i >= lead + daysInMonth) {
        dayNum = i - lead - daysInMonth + 1
        inMonth = false
      } else {
        dayNum = i - lead + 1
        isToday = (year === tY && month === tM && dayNum === tD)
      }
      out.push({ day: dayNum, inMonth: inMonth, isToday: isToday })
    }
    return out
  }

  component VitalRing: RowLayout {
    id: ring
    property string label: ""
    property real value: 0
    property color ringColor: root.accent
    property string valueText: Math.round(Math.max(0, Math.min(1, value)) * 100) + "%"
    property string badge: ""

    spacing: Math.round(7 * root.wScale)

    Item {
      width: Math.round(34 * root.wScale)
      height: width
      Layout.preferredWidth: width
      Layout.preferredHeight: height

      CircularProgress {
        anchors.fill: parent
        implicitSize: parent.width
        value: Math.max(0, Math.min(1, ring.value))
        strokeWidth: Math.max(2, Math.round(3 * root.wScale))
        spacing: 0
        hasEndIndicator: false
        fgColour: ring.ringColor
        bgColour: root.trackColor
      }

      MText {
        anchors.centerIn: parent
        text: ring.badge !== ""
          ? ring.badge
          : Math.round(Math.max(0, Math.min(1, ring.value)) * 100)
        font.family: Tk.clock
        font.pointSize: Math.max(6, Math.round(8 * root.wScale))
        weight: Font.DemiBold
        axes: ({})
        color: root.ink
      }
    }

    ColumnLayout {
      spacing: 0
      MText {
        text: ring.label
        font.pointSize: Math.max(6, Math.round(7.5 * root.wScale))
        font.letterSpacing: 1.2
        weight: Font.DemiBold
        color: root.inkMuted
      }
      MText {
        text: ring.valueText
        font.pointSize: Math.max(6, Math.round(9.5 * root.wScale))
        weight: Font.Medium
        color: root.ink
      }
    }
  }

  implicitWidth: stack.implicitWidth
  implicitHeight: stack.implicitHeight

  ColumnLayout {
    id: stack
    anchors.fill: parent
    spacing: Math.round(8 * root.wScale)

    // =========================================================== 1. Weather
    WidgetCard {
      visible: root.wantWeather
      Layout.preferredWidth: root.cardWidth
      Layout.fillWidth: true
      widgetStyle: root.cfg.style
      plateOpacity: root.cfg.background.opacity
      shadowEnabled: root.cfg.shadow.enabled
      shadowOpacity: root.cfg.shadow.opacity
      shadowBlur: root.cfg.shadow.blur
      widgetScale: root.wScale
      padY: Math.round(10 * root.wScale)
      contentSpacing: Math.round(7 * root.wScale)

      // Hero row: icon + temperature | city + condition
      RowLayout {
        Layout.fillWidth: true
        spacing: Math.round(10 * root.wScale)

        MIcon {
          text: Sys.weatherIcon || "cloud"
          fill: 1
          size: Math.round(30 * root.wScale)
          color: root.accent
          Layout.alignment: Qt.AlignVCenter
        }

        MText {
          text: Sys.temp
          font.family: Tk.clock
          font.pointSize: Math.max(10, Math.round(24 * root.wScale))
          weight: Font.DemiBold
          axes: ({})
          color: root.ink
          Layout.alignment: Qt.AlignVCenter
          animate: true
        }

        Item { Layout.fillWidth: true }

        ColumnLayout {
          spacing: Math.round(1 * root.wScale)
          Layout.alignment: Qt.AlignVCenter

          MText {
            Layout.alignment: Qt.AlignRight
            text: (Sys.city || "LOCAL").toUpperCase()
            font.pointSize: Math.max(6, Math.round(8.5 * root.wScale))
            font.letterSpacing: 1.8
            weight: Font.DemiBold
            color: root.accentAlt
          }
          MText {
            Layout.alignment: Qt.AlignRight
            text: Sys.weatherDesc || "Weather"
            font.pointSize: Math.max(7, Math.round(10.5 * root.wScale))
            color: root.inkMuted
            elide: Text.ElideRight
          }
        }
      }

      // Subtle divider
      Rectangle {
        Layout.fillWidth: true
        height: 1
        color: root.hairline
      }

      // Quiet metadata row: feels like · humidity · sunset
      RowLayout {
        Layout.fillWidth: true
        spacing: Math.round(8 * root.wScale)

        RowLayout {
          spacing: Math.round(3 * root.wScale)
          MIcon { text: "thermostat"; size: Math.round(12 * root.wScale); color: root.inkMuted; opacity: 0.8 }
          MText {
            text: "Feels " + Sys.feelsLike
            font.pointSize: Math.max(6, Math.round(9 * root.wScale))
            color: root.inkMuted
          }
        }

        Item { Layout.fillWidth: true }

        RowLayout {
          spacing: Math.round(3 * root.wScale)
          visible: Sys.humidity > 0
          MIcon { text: "water_drop"; size: Math.round(12 * root.wScale); color: root.inkMuted; opacity: 0.8 }
          MText {
            text: Sys.humidity + "%"
            font.pointSize: Math.max(6, Math.round(9 * root.wScale))
            color: root.inkMuted
          }
        }

        Item { Layout.fillWidth: true; visible: !!Sys.sunsetIso }

        RowLayout {
          spacing: Math.round(3 * root.wScale)
          visible: !!Sys.sunsetIso
          MIcon { text: "wb_twilight"; size: Math.round(12 * root.wScale); color: root.accentWarm; opacity: 0.85 }
          MText {
            text: Sys.sunset
            font.pointSize: Math.max(6, Math.round(9 * root.wScale))
            color: root.inkMuted
          }
        }
      }

      // Compact 3-day outlook (only shown once forecast arrives)
      RowLayout {
        Layout.fillWidth: true
        spacing: Math.round(6 * root.wScale)
        visible: Sys.forecast && Sys.forecast.length >= 4

        Repeater {
          model: Sys.forecast && Sys.forecast.length >= 4 ? Sys.forecast.slice(1, 4) : []
          delegate: Rectangle {
            required property var modelData
            Layout.fillWidth: true
            implicitHeight: dayRow.implicitHeight + Math.round(8 * root.wScale)
            radius: Math.round(10 * root.wScale)
            color: Qt.rgba(root.ink.r, root.ink.g, root.ink.b, Colours.light ? 0.045 : 0.06)

            RowLayout {
              id: dayRow
              anchors.centerIn: parent
              spacing: Math.round(4 * root.wScale)

              MText {
                text: root.dayAbbrev(modelData.date)
                font.pointSize: Math.max(6, Math.round(8 * root.wScale))
                font.letterSpacing: 0.8
                weight: Font.Medium
                color: root.inkMuted
              }
              MIcon {
                text: Sys.weatherIconFor(modelData.code, 1)
                size: Math.round(13 * root.wScale)
                color: root.accent
              }
              MText {
                text: Math.round(modelData.max) + "°"
                font.family: Tk.clock
                font.pointSize: Math.max(6, Math.round(9 * root.wScale))
                weight: Font.Medium
                axes: ({})
                color: root.ink
              }
            }
          }
        }
      }
    }

    // ===================================================== 2. System vitals
    WidgetCard {
      visible: root.wantVitals
      Layout.preferredWidth: root.cardWidth
      Layout.fillWidth: true
      widgetStyle: root.cfg.style
      plateOpacity: root.cfg.background.opacity
      shadowEnabled: root.cfg.shadow.enabled
      shadowOpacity: root.cfg.shadow.opacity
      shadowBlur: root.cfg.shadow.blur
      widgetScale: root.wScale
      padY: Math.round(10 * root.wScale)
      contentSpacing: Math.round(7 * root.wScale)

      RowLayout {
        Layout.fillWidth: true
        spacing: Math.round(6 * root.wScale)

        VitalRing {
          label: "CPU"
          value: Sys.cpu
          ringColor: Sys.cpu > 0.85 ? Colours.m3error : root.accent
          valueText: Sys.cpuTemp > 0 ? Math.round(Sys.cpuTemp) + "°" : Math.round(Sys.cpu * 100) + "%"
        }

        Item { Layout.fillWidth: true }

        VitalRing {
          label: "MEM"
          value: Sys.mem
          ringColor: Sys.mem > 0.85 ? Colours.m3error : root.accentAlt
          valueText: Sys.memTotalGb > 0 ? Sys.memUsedGb.toFixed(1) + "G" : Math.round(Sys.mem * 100) + "%"
        }

        Item { Layout.fillWidth: true }

        VitalRing {
          label: root.hasBattery ? "BAT" : "DSK"
          value: root.hasBattery ? root.batDev.percentage : Sys.disk
          ringColor: {
            if (root.hasBattery) {
              if (root.batCharging) return root.accent
              return root.batDev.percentage < 0.2 ? Colours.m3error : root.accentWarm
            }
            return Sys.disk > 0.88 ? Colours.m3error : root.accentWarm
          }
          valueText: root.hasBattery
            ? (root.batCharging ? "Chg" : "Bat")
            : Math.round(Sys.disk * 100) + "%"
        }
      }

      Rectangle {
        Layout.fillWidth: true
        height: 1
        color: root.hairline
      }

      RowLayout {
        Layout.fillWidth: true
        spacing: Math.round(6 * root.wScale)

        Rectangle {
          width: Math.round(5 * root.wScale)
          height: width
          radius: width / 2
          color: root.accent
          opacity: 0.85
        }

        MText {
          text: "up " + root.shortUptime
          font.pointSize: Math.max(6, Math.round(8.5 * root.wScale))
          color: root.inkMuted
        }

        Item { Layout.fillWidth: true }

        MText {
          text: Sys.downSpeed > 1024
            ? "↓ " + Sys.fmtBytes(Sys.downSpeed, true)
            : (Sys.wifi && Sys.ssid ? Sys.ssid : (Sys.ethernet ? "Ethernet" : "Offline"))
          font.pointSize: Math.max(6, Math.round(8.5 * root.wScale))
          color: root.inkMuted
          elide: Text.ElideRight
        }
      }
    }

    // ======================================================== 3. Screen Time
    WidgetCard {
      visible: root.wantScreenTime
      Layout.preferredWidth: root.cardWidth
      Layout.fillWidth: true
      widgetStyle: root.cfg.style
      plateOpacity: root.cfg.background.opacity
      shadowEnabled: root.cfg.shadow.enabled
      shadowOpacity: root.cfg.shadow.opacity
      shadowBlur: root.cfg.shadow.blur
      widgetScale: root.wScale
      padY: Math.round(10 * root.wScale)
      contentSpacing: Math.round(7 * root.wScale)

      // Hero row: icon + today's total | label + 7-day bar sparkline
      RowLayout {
        Layout.fillWidth: true
        spacing: Math.round(8 * root.wScale)

        MIcon {
          text: "hourglass_top"
          fill: 0
          size: Math.round(20 * root.wScale)
          color: root.accent
          Layout.alignment: Qt.AlignVCenter
        }

        ColumnLayout {
          spacing: 0
          Layout.alignment: Qt.AlignVCenter

          MText {
            text: root.fmtDuration(root.stTodayTotal)
            font.family: Tk.clock
            font.pointSize: Math.max(9, Math.round(16 * root.wScale))
            weight: Font.DemiBold
            axes: ({})
            color: root.ink
            animate: true
          }
          MText {
            text: root.stWeekAvg > 0 ? "SCREEN TIME · AVG " + root.fmtCompactDuration(root.stWeekAvg) : "SCREEN TIME"
            font.pointSize: Math.max(5.5, Math.round(7 * root.wScale))
            font.letterSpacing: 1.0
            weight: Font.DemiBold
            color: root.inkMuted
          }
        }

        Item { Layout.fillWidth: true }

        // Delicate 7-day vertical bar sparkline
        RowLayout {
          visible: root.stWeekBars.length > 0
          Layout.alignment: Qt.AlignVCenter
          Layout.preferredHeight: Math.round(26 * root.wScale)
          spacing: Math.round(3 * root.wScale)

          Repeater {
            model: root.stWeekBars
            delegate: Rectangle {
              required property var modelData
              Layout.alignment: Qt.AlignBottom
              width: Math.max(3, Math.round(5 * root.wScale))
              height: Math.max(3, Math.round(24 * root.wScale * modelData.ratio))
              radius: width / 2
              color: modelData.isToday
                ? root.accent
                : Qt.rgba(root.ink.r, root.ink.g, root.ink.b, Colours.light ? 0.16 : 0.22)
              Behavior on height { Anim { type: "standardSmall" } }
            }
          }
        }
      }

      Rectangle {
        Layout.fillWidth: true
        height: 1
        color: root.hairline
      }

      // Segmented app breakdown bar
      RowLayout {
        id: segBar
        visible: root.stTopApps.length > 0
        Layout.fillWidth: true
        Layout.preferredHeight: Math.max(4, Math.round(5 * root.wScale))
        spacing: Math.round(2 * root.wScale)

        readonly property var segColors: [
          root.accent,
          Qt.rgba(root.accentAlt.r, root.accentAlt.g, root.accentAlt.b, 0.68),
          Qt.rgba(root.ink.r, root.ink.g, root.ink.b, Colours.light ? 0.34 : 0.42)
        ]
        readonly property real topRatioSum: {
          let s = 0
          for (let i = 0; i < root.stTopApps.length; i++) s += root.stTopApps[i].ratio
          return Math.min(1, s)
        }

        Repeater {
          model: root.stTopApps
          delegate: Rectangle {
            required property var modelData
            required property int index
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.preferredWidth: Math.max(4, Math.round(modelData.ratio * 1000))
            radius: height / 2
            color: segBar.segColors[index % segBar.segColors.length]
          }
        }

        Rectangle {
          visible: segBar.topRatioSum < 0.96
          Layout.fillWidth: true
          Layout.fillHeight: true
          Layout.preferredWidth: Math.max(4, Math.round((1 - segBar.topRatioSum) * 1000))
          radius: height / 2
          color: root.trackColor
        }
      }

      // Compact top-apps legend (single line, evenly spaced)
      RowLayout {
        id: legendRow
        visible: root.stTopApps.length > 0
        Layout.fillWidth: true
        spacing: Math.round(6 * root.wScale)

        readonly property var dotColors: segBar.segColors

        Repeater {
          model: root.stTopApps
          delegate: RowLayout {
            id: appLegend
            required property var modelData
            required property int index
            spacing: Math.round(3 * root.wScale)
            Layout.fillWidth: index < root.stTopApps.length - 1

            Rectangle {
              width: Math.round(5 * root.wScale)
              height: width
              radius: width / 2
              color: legendRow.dotColors[appLegend.index % legendRow.dotColors.length]
            }
            MText {
              text: appLegend.modelData.name
              font.pointSize: Math.max(6, Math.round(8 * root.wScale))
              color: root.ink
              elide: Text.ElideRight
              Layout.maximumWidth: Math.round(58 * root.wScale)
            }
            MText {
              text: root.fmtCompactDuration(appLegend.modelData.ms)
              font.pointSize: Math.max(6, Math.round(8 * root.wScale))
              color: root.inkMuted
            }
            Item {
              visible: appLegend.index < root.stTopApps.length - 1
              Layout.fillWidth: true
            }
          }
        }
      }

      MText {
        visible: root.stTopApps.length === 0
        text: "No activity recorded yet today"
        font.pointSize: Math.max(6, Math.round(8.5 * root.wScale))
        color: root.inkMuted
      }
    }

    // ======================================================== 3b. Larper Todos
    WidgetCard {
      visible: root.wantTodos
      Layout.preferredWidth: root.cardWidth
      Layout.fillWidth: true
      widgetStyle: root.cfg.style
      plateOpacity: root.cfg.background.opacity
      shadowEnabled: root.cfg.shadow.enabled
      shadowOpacity: root.cfg.shadow.opacity
      shadowBlur: root.cfg.shadow.blur
      widgetScale: root.wScale
      padY: Math.round(10 * root.wScale)
      contentSpacing: Math.round(7 * root.wScale)

      // Hero header: icon + active count | label + subtle open-larper action
      RowLayout {
        Layout.fillWidth: true
        spacing: Math.round(8 * root.wScale)

        MIcon {
          text: root.todosActiveCount > 0 ? "checklist" : "task_alt"
          fill: root.todosActiveCount === 0 ? 1 : 0
          size: Math.round(20 * root.wScale)
          color: root.todosOverdueCount > 0 ? Colours.m3error : root.accent
          Layout.alignment: Qt.AlignVCenter
        }

        ColumnLayout {
          spacing: 0
          Layout.alignment: Qt.AlignVCenter

          RowLayout {
            spacing: Math.round(6 * root.wScale)
            MText {
              text: String(root.todosActiveCount)
              font.family: Tk.clock
              font.pointSize: Math.max(9, Math.round(16 * root.wScale))
              weight: Font.DemiBold
              axes: ({})
              color: root.ink
              animate: true
            }
            Rectangle {
              visible: root.todosOverdueCount > 0
              radius: 999
              implicitHeight: Math.round(15 * root.wScale)
              implicitWidth: overdueLbl.implicitWidth + Math.round(10 * root.wScale)
              color: Qt.rgba(Colours.m3error.r, Colours.m3error.g, Colours.m3error.b, Colours.light ? 0.14 : 0.22)
              Layout.alignment: Qt.AlignVCenter
              MText {
                id: overdueLbl
                anchors.centerIn: parent
                text: root.todosOverdueCount + " late"
                font.pointSize: Math.max(5.5, Math.round(6.8 * root.wScale))
                weight: Font.DemiBold
                color: Colours.m3error
              }
            }
          }

          MText {
            text: root.todosDoneToday > 0
              ? "LARPER · " + root.todosDoneToday + " DONE TODAY"
              : (root.todosTodayCount > 0 ? "LARPER · " + root.todosTodayCount + " TODAY" : "LARPER · TODOS")
            font.pointSize: Math.max(5.5, Math.round(7 * root.wScale))
            font.letterSpacing: 1.0
            weight: Font.DemiBold
            color: root.inkMuted
          }
        }

        Item { Layout.fillWidth: true }

        // Quiet open-in-workspace-4 pill button
        Rectangle {
          width: Math.round(24 * root.wScale)
          height: width
          radius: width / 2
          color: openLarperMa.containsMouse
            ? Qt.rgba(root.accent.r, root.accent.g, root.accent.b, Colours.light ? 0.16 : 0.24)
            : Qt.rgba(root.ink.r, root.ink.g, root.ink.b, Colours.light ? 0.05 : 0.07)
          Behavior on color { CAnim {} }
          Layout.alignment: Qt.AlignVCenter

          MIcon {
            anchors.centerIn: parent
            text: "open_in_new"
            size: Math.round(13 * root.wScale)
            color: openLarperMa.containsMouse ? root.accent : root.inkMuted
          }
          MouseArea {
            id: openLarperMa
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.focusLarper()
          }
        }
      }

      Rectangle {
        Layout.fillWidth: true
        height: 1
        color: root.hairline
      }

      // Active task rows
      ColumnLayout {
        visible: root.todosItems.length > 0
        Layout.fillWidth: true
        spacing: Math.round(6 * root.wScale)

        Repeater {
          model: root.todosItems
          delegate: RowLayout {
            id: todoRow
            required property var modelData
            required property int index
            readonly property bool pendingDone: !!root.todosPendingDone[modelData.id]
            readonly property bool isOverdue: !!modelData.is_overdue
            readonly property bool isToday: modelData.bucket === "today"
            readonly property bool isHigh: modelData.priority === "high"
            readonly property color ringCol: {
              if (pendingDone) return root.accent
              if (isOverdue) return Colours.m3error
              if (isHigh) return root.accentWarm
              if (isToday) return root.accent
              return Qt.rgba(root.inkMuted.r, root.inkMuted.g, root.inkMuted.b, 0.72)
            }

            Layout.fillWidth: true
            spacing: Math.round(9 * root.wScale)
            opacity: pendingDone ? 0.48 : 1.0
            Behavior on opacity { Anim { type: "effects" } }

            // Interactive completion checkbox
            Item {
              width: Math.round(18 * root.wScale)
              height: width
              Layout.preferredWidth: width
              Layout.preferredHeight: width
              Layout.alignment: Qt.AlignTop
              Layout.topMargin: Math.round(2 * root.wScale)

              Rectangle {
                anchors.centerIn: parent
                width: Math.round(15 * root.wScale)
                height: width
                radius: width / 2
                color: todoRow.pendingDone
                  ? root.accent
                  : (chkMa.containsMouse
                    ? Qt.rgba(todoRow.ringCol.r, todoRow.ringCol.g, todoRow.ringCol.b, 0.18)
                    : "transparent")
                border.width: 1.5
                border.color: todoRow.ringCol
                Behavior on color { CAnim {} }

                MIcon {
                  anchors.centerIn: parent
                  visible: todoRow.pendingDone || chkMa.containsMouse
                  text: "check"
                  size: Math.round(10 * root.wScale)
                  color: todoRow.pendingDone ? Colours.m3onPrimary : todoRow.ringCol
                }
              }

              MouseArea {
                id: chkMa
                anchors.fill: parent
                hoverEnabled: true
                enabled: !todoRow.pendingDone
                cursorShape: Qt.PointingHandCursor
                onClicked: root.completeTodo(todoRow.modelData.id)
              }
            }

            // Title + compact metadata
            ColumnLayout {
              Layout.fillWidth: true
              spacing: Math.round(1.5 * root.wScale)

              MText {
                Layout.fillWidth: true
                text: todoRow.modelData.title || ""
                font.pointSize: Math.max(7, Math.round(9.4 * root.wScale))
                weight: Font.Medium
                color: root.ink
                font.strikeout: todoRow.pendingDone
                wrapMode: Text.WordWrap
                maximumLineCount: 2
                elide: Text.ElideRight
              }

              RowLayout {
                visible: !!(todoRow.modelData.due_label || todoRow.modelData.project || todoRow.isHigh)
                Layout.fillWidth: true
                spacing: Math.round(5 * root.wScale)

                MText {
                  visible: !!todoRow.modelData.due_label
                  text: todoRow.modelData.due_label || ""
                  font.pointSize: Math.max(5.8, Math.round(7.6 * root.wScale))
                  weight: (todoRow.isOverdue || todoRow.isToday) ? Font.DemiBold : Font.Normal
                  color: todoRow.isOverdue
                    ? Colours.m3error
                    : (todoRow.isToday ? root.accent : root.inkMuted)
                }

                MText {
                  visible: !!(todoRow.modelData.due_label && todoRow.modelData.project)
                  text: "·"
                  font.pointSize: Math.max(5.8, Math.round(7.6 * root.wScale))
                  color: root.inkMuted
                  opacity: 0.55
                }

                MText {
                  visible: !!todoRow.modelData.project
                  text: todoRow.modelData.project || ""
                  font.pointSize: Math.max(5.8, Math.round(7.6 * root.wScale))
                  weight: Font.Medium
                  color: root.accentAlt
                  elide: Text.ElideRight
                }

                Rectangle {
                  visible: todoRow.isHigh
                  radius: 999
                  implicitHeight: Math.round(12 * root.wScale)
                  implicitWidth: prioLbl.implicitWidth + Math.round(8 * root.wScale)
                  color: Qt.rgba(root.accentWarm.r, root.accentWarm.g, root.accentWarm.b, Colours.light ? 0.16 : 0.22)
                  MText {
                    id: prioLbl
                    anchors.centerIn: parent
                    text: "HIGH"
                    font.pointSize: Math.max(5, Math.round(6.0 * root.wScale))
                    font.letterSpacing: 0.6
                    weight: Font.DemiBold
                    color: root.accentWarm
                  }
                }

                Item { Layout.fillWidth: true }
              }
            }
          }
        }
      }

      // Overflow footer
      RowLayout {
        visible: root.todosRemaining > 0
        Layout.fillWidth: true
        Layout.topMargin: Math.round(1 * root.wScale)
        MText {
          text: "+" + root.todosRemaining + " more in Larper"
          font.pointSize: Math.max(6, Math.round(7.8 * root.wScale))
          weight: Font.Medium
          color: moreMa.containsMouse ? root.accent : root.inkMuted
          MouseArea {
            id: moreMa
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.focusLarper()
          }
        }
        Item { Layout.fillWidth: true }
      }

      // Empty / DB-unavailable calm state
      RowLayout {
        visible: root.todosItems.length === 0
        Layout.fillWidth: true
        spacing: Math.round(6 * root.wScale)
        MIcon {
          text: root.todosOk ? "done_all" : "cloud_off"
          size: Math.round(14 * root.wScale)
          color: root.todosOk ? root.accent : root.inkMuted
          opacity: 0.85
        }
        MText {
          text: root.todosOk ? "All caught up" : "Waiting for Larper notes.db"
          font.pointSize: Math.max(6, Math.round(8.5 * root.wScale))
          color: root.inkMuted
        }
      }
    }

    // =============================================================== 4. Music
    WidgetCard {
      visible: root.showMediaCard
      Layout.preferredWidth: root.cardWidth
      Layout.fillWidth: true
      widgetStyle: root.cfg.style
      plateOpacity: root.cfg.background.opacity
      shadowEnabled: root.cfg.shadow.enabled
      shadowOpacity: root.cfg.shadow.opacity
      shadowBlur: root.cfg.shadow.blur
      widgetScale: root.wScale
      padY: Math.round(10 * root.wScale)
      contentSpacing: Math.round(7 * root.wScale)

      RowLayout {
        Layout.fillWidth: true
        spacing: Math.round(10 * root.wScale)

        // Cover art when active; quiet circular disc emblem when idle
        Item {
          width: Math.round(36 * root.wScale)
          height: width
          Layout.preferredWidth: width
          Layout.preferredHeight: height

          CoverArt {
            anchors.fill: parent
            visible: !!root.player && !!(root.player.trackArtUrl)
            source: root.player && root.player.trackArtUrl ? root.player.trackArtUrl : ""
            playing: root.mediaPlaying
            shapeName: "cookie12"
          }

          Rectangle {
            anchors.fill: parent
            visible: !root.player || !(root.player.trackArtUrl)
            radius: width / 2
            color: Qt.rgba(root.accent.r, root.accent.g, root.accent.b, Colours.light ? 0.12 : 0.18)
            border.width: 1
            border.color: Qt.rgba(root.accent.r, root.accent.g, root.accent.b, Colours.light ? 0.22 : 0.28)

            MIcon {
              anchors.centerIn: parent
              text: root.mediaPlaying ? "graphic_eq" : "music_note"
              fill: 1
              size: Math.round(18 * root.wScale)
              color: root.player ? root.accent : root.inkMuted
              opacity: root.player ? 1.0 : 0.75
            }
          }
        }

        ColumnLayout {
          Layout.fillWidth: true
          spacing: Math.round(1 * root.wScale)

          MText {
            Layout.fillWidth: true
            text: root.player
              ? (root.player.trackTitle || Sys.playerName(root.player))
              : "Nothing playing"
            font.pointSize: Math.max(7, Math.round(10 * root.wScale))
            weight: root.player ? Font.DemiBold : Font.Medium
            color: root.player ? root.ink : root.inkMuted
            elide: Text.ElideRight
            animate: true
          }
          MText {
            Layout.fillWidth: true
            text: root.player
              ? (root.player.trackArtist || Sys.playerName(root.player))
              : "Music · idle"
            font.pointSize: Math.max(6, Math.round(8.5 * root.wScale))
            color: root.inkMuted
            opacity: root.player ? 1.0 : 0.75
            elide: Text.ElideRight
            animate: true
          }
        }

        // Compact inline transport controls
        RowLayout {
          spacing: Math.round(2 * root.wScale)
          opacity: root.player ? 1.0 : 0.45

          Item {
            width: Math.round(22 * root.wScale); height: width
            MIcon {
              anchors.centerIn: parent
              text: "skip_previous"
              size: Math.round(16 * root.wScale)
              color: prevMa.containsMouse && root.player ? root.accent : root.inkMuted
            }
            MouseArea {
              id: prevMa
              anchors.fill: parent
              enabled: !!(root.player && root.player.canGoPrevious)
              hoverEnabled: true
              cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
              onClicked: if (root.player && root.player.canGoPrevious) root.player.previous()
            }
          }

          Rectangle {
            width: Math.round(26 * root.wScale); height: width
            radius: width / 2
            color: playMa.containsMouse && root.player
              ? root.accent
              : Qt.rgba(root.accent.r, root.accent.g, root.accent.b, Colours.light ? 0.14 : 0.22)
            Behavior on color { CAnim {} }

            MIcon {
              anchors.centerIn: parent
              text: root.mediaPlaying ? "pause" : "play_arrow"
              fill: 1
              size: Math.round(16 * root.wScale)
              color: playMa.containsMouse && root.player ? Colours.m3onPrimary : root.accent
            }
            MouseArea {
              id: playMa
              anchors.fill: parent
              enabled: !!(root.player && root.player.canTogglePlaying)
              hoverEnabled: true
              cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
              onClicked: if (root.player && root.player.canTogglePlaying) root.player.togglePlaying()
            }
          }

          Item {
            width: Math.round(22 * root.wScale); height: width
            MIcon {
              anchors.centerIn: parent
              text: "skip_next"
              size: Math.round(16 * root.wScale)
              color: nextMa.containsMouse && root.player ? root.accent : root.inkMuted
            }
            MouseArea {
              id: nextMa
              anchors.fill: parent
              enabled: !!(root.player && root.player.canGoNext)
              hoverEnabled: true
              cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
              onClicked: if (root.player && root.player.canGoNext) root.player.next()
            }
          }
        }
      }

      // Hairline seek progress
      Rectangle {
        readonly property real len: root.player ? root.player.length : 0
        readonly property real ratio: len > 0 ? Math.max(0, Math.min(1, root.player.position / len)) : 0
        visible: len > 0
        Layout.fillWidth: true
        height: Math.max(2, Math.round(2.5 * root.wScale))
        radius: height / 2
        color: root.trackColor

        Rectangle {
          width: parent.width * parent.ratio
          height: parent.height
          radius: parent.radius
          color: root.accent
          Behavior on width { Anim { type: "standardSmall" } }
        }
      }
    }

    // ===================================================== 5. Calendar & Clock
    WidgetCard {
      visible: root.wantCalendar
      Layout.preferredWidth: root.cardWidth
      Layout.fillWidth: true
      widgetStyle: root.cfg.style
      plateOpacity: root.cfg.background.opacity
      shadowEnabled: root.cfg.shadow.enabled
      shadowOpacity: root.cfg.shadow.opacity
      shadowBlur: root.cfg.shadow.blur
      widgetScale: root.wScale
      padY: Math.round(10 * root.wScale)
      contentSpacing: Math.round(7 * root.wScale)

      // Time & Date hero header
      RowLayout {
        Layout.fillWidth: true
        spacing: Math.round(8 * root.wScale)

        RowLayout {
          spacing: Math.round(3 * root.wScale)
          Layout.alignment: Qt.AlignVCenter

          MText {
            text: root.use24h
              ? Qt.formatTime(root.nowDate, "HH:mm")
              : Qt.formatTime(root.nowDate, "h:mm")
            font.family: Tk.clock
            font.pointSize: Math.max(10, Math.round(23 * root.wScale))
            weight: Font.DemiBold
            axes: ({})
            color: root.ink
            animate: true
          }
          MText {
            visible: !root.use24h
            text: Qt.formatTime(root.nowDate, "AP")
            font.pointSize: Math.max(6, Math.round(8 * root.wScale))
            font.letterSpacing: 0.8
            weight: Font.DemiBold
            color: root.accentAlt
            Layout.alignment: Qt.AlignBottom
            Layout.bottomMargin: Math.round(4 * root.wScale)
          }
        }

        Item { Layout.fillWidth: true }

        ColumnLayout {
          spacing: 0
          Layout.alignment: Qt.AlignVCenter

          MText {
            Layout.alignment: Qt.AlignRight
            text: Qt.formatDate(root.nowDate, "dddd").toUpperCase()
            font.pointSize: Math.max(6, Math.round(8 * root.wScale))
            font.letterSpacing: 1.5
            weight: Font.DemiBold
            color: root.accentAlt
          }
          MText {
            Layout.alignment: Qt.AlignRight
            text: Qt.formatDate(root.nowDate, "MMM d, yyyy")
            font.pointSize: Math.max(6.5, Math.round(9.5 * root.wScale))
            color: root.inkMuted
          }
        }
      }

      Rectangle {
        Layout.fillWidth: true
        height: 1
        color: root.hairline
      }

      // Month label + subtle prev/next controls
      RowLayout {
        Layout.fillWidth: true
        spacing: Math.round(4 * root.wScale)

        Item {
          width: Math.round(20 * root.wScale); height: width
          MIcon {
            anchors.centerIn: parent
            text: "chevron_left"
            size: Math.round(14 * root.wScale)
            color: prevMonthMa.containsMouse ? root.accent : root.inkMuted
          }
          MouseArea {
            id: prevMonthMa
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.calOffset -= 1
          }
        }

        MText {
          Layout.fillWidth: true
          horizontalAlignment: Text.AlignHCenter
          text: root.calMonthLabel.toUpperCase()
          font.pointSize: Math.max(6, Math.round(7.8 * root.wScale))
          font.letterSpacing: 1.4
          weight: Font.DemiBold
          color: root.calOffset === 0 ? root.ink : root.accent
        }

        Item {
          width: Math.round(20 * root.wScale); height: width
          MIcon {
            anchors.centerIn: parent
            text: "chevron_right"
            size: Math.round(14 * root.wScale)
            color: nextMonthMa.containsMouse ? root.accent : root.inkMuted
          }
          MouseArea {
            id: nextMonthMa
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.calOffset += 1
          }
        }
      }

      // Weekday header (Mon..Sun)
      GridLayout {
        Layout.fillWidth: true
        columns: 7
        columnSpacing: 0
        rowSpacing: Math.round(2 * root.wScale)

        Repeater {
          model: ["M", "T", "W", "T", "F", "S", "S"]
          delegate: MText {
            required property string modelData
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            text: modelData
            font.pointSize: Math.max(5.5, Math.round(7 * root.wScale))
            font.letterSpacing: 0.6
            weight: Font.DemiBold
            color: root.inkMuted
            opacity: 0.72
          }
        }

        Repeater {
          model: root.calCells
          delegate: Item {
            id: dayCell
            required property var modelData
            Layout.fillWidth: true
            implicitHeight: Math.round(20 * root.wScale)

            Rectangle {
              anchors.centerIn: parent
              visible: dayCell.modelData.isToday
              width: Math.round(20 * root.wScale)
              height: width
              radius: width / 2
              color: root.accent
            }

            MText {
              anchors.centerIn: parent
              text: dayCell.modelData.day
              font.family: Tk.clock
              font.pointSize: Math.max(6, Math.round(8.2 * root.wScale))
              weight: dayCell.modelData.isToday ? Font.DemiBold : Font.Normal
              axes: ({})
              color: dayCell.modelData.isToday
                ? Colours.m3onPrimary
                : root.ink
              opacity: dayCell.modelData.isToday
                ? 1.0
                : (dayCell.modelData.inMonth ? 0.92 : 0.28)
            }
          }
        }
      }
    }
  }
}
