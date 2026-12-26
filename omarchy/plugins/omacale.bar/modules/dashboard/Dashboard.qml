import QtQuick
import Quickshell.Widgets
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Mpris
import "../.."

// Caelestia dashboard: a tab bar over Dashboard / Media / Performance /
// Weather pages, sliding horizontally between them.
Item {
  id: root

  property var host
  property bool active: false
  property int tab: 0
  readonly property var cfg: Config.o.dashboard
  readonly property var allTabs: [
    { id: "dashboard", icon: "dashboard", text: "Dashboard", page: dash },
    { id: "media", icon: "queue_music", text: "Media", page: media },
    { id: "performance", icon: "speed", text: "Performance", page: perf },
    { id: "weather", icon: "cloud", text: "Weather", page: weather }
  ]
  readonly property var tabs: {
    const t = allTabs.filter(x => cfg.tabs[x.id])
    return t.length ? t : [allTabs[0]]
  }
  onTabsChanged: tab = Math.min(tab, tabs.length - 1)
  function selectTab(id) {
    const i = tabs.findIndex(t => t.id === id)
    if (i >= 0) tab = i
  }

  readonly property Item page: tabs[Math.min(tab, tabs.length - 1)].page
  // Keys (ScreenScope's drawer cursor): the tab bar and the page on show --
  // not the strip, whose other pages sit clipped beside it. Tab / Shift+Tab
  // and 1..4 change tabs.
  readonly property var navRoots: [tabBar, page]
  function navTab(d) { tab = (tab + d + tabs.length) % tabs.length }
  function navTabAt(n) { if (n >= 1 && n <= tabs.length) tab = n - 1 }
  // The current tab's cursor stop, so Tab / 1..4 carry a cursor that is on
  // the tab bar along to the new tab.
  function navTabStop() { const it = tabRep.itemAt(tab); return it ? it.stop : null }
  function inTabBar(item) {
    for (let p = item; p; p = p.parent) if (p === tabBar) return true
    return false
  }
  readonly property bool h12: Sys.h12
  readonly property real margins: Tk.padding.large

  implicitWidth: page.implicitWidth + margins * 2
  implicitHeight: tabBar.implicitHeight + tabBar.y + page.implicitHeight + margins * 2
  Behavior on implicitWidth { Anim {} }
  Behavior on implicitHeight { Anim {} }

  // Released on destruction too: a ScreenScope torn down while the dashboard
  // was open (monitor unplugged, plugins reloaded) would otherwise leak the
  // hold and leave Sys polling for the rest of the session.
  // Built on demand (usually already open): the `active` binding lands after
  // the default, so onActiveChanged fires on creation as well -- no
  // Component.onCompleted twin, or the hold is taken twice and never released.
  onActiveChanged: Sys.resourcesWanted += active ? 1 : -1
  Component.onDestruction: if (active) Sys.resourcesWanted -= 1

  readonly property var player: Sys.player
  SystemClock { id: clock; precision: SystemClock.Seconds }

  // --------------------------------------------------------------- tabs
  // Clean compact segmented tab bar matching the smoked-glass bar aesthetic
  Item {
    id: tabBar
    readonly property bool navRow: true
    function navEnter() { return root.navTabStop() }
    x: root.margins
    y: Math.max(0, root.margins - Tk.border)
    width: root.width - root.margins * 2
    implicitHeight: Tk.px(38)

    Rectangle {
      id: tabTrack
      anchors.fill: parent
      radius: Tk.rounding.medium
      color: Colours.light
        ? Qt.alpha(Colours.m3onSurface, 0.05)
        : Qt.alpha(Colours.palette.m3surfaceContainerLowest, 0.52)
      border.width: 1
      border.color: Colours.light
        ? Qt.alpha(Colours.m3onSurface, 0.09)
        : Qt.alpha(Colours.m3primary, 0.12)

      // Sliding active tab pill
      Rectangle {
        id: indicator
        readonly property real pad: Tk.px(3)
        readonly property real slot: (tabTrack.width - pad * 2) / Math.max(1, root.tabs.length)
        x: pad + slot * root.tab
        y: pad
        width: slot
        height: tabTrack.height - pad * 2
        radius: Math.max(4, Tk.rounding.medium - pad)
        color: Colours.light
          ? Colours.palette.m3surfaceContainerLowest
          : Qt.alpha(Colours.m3primary, 0.16)
        border.width: 1
        border.color: Colours.light
          ? Qt.alpha(Colours.m3onSurface, 0.12)
          : Qt.alpha(Colours.m3primary, 0.36)
        Behavior on x { Anim { type: "fastSpatial" } }
      }

      RowLayout {
        id: tabRow
        anchors.fill: parent
        anchors.margins: Tk.px(3)
        spacing: 0
        Repeater {
          id: tabRep
          model: root.tabs
          Item {
            id: t
            required property var modelData
            required property int index
            readonly property bool current: root.tab === index
            readonly property Item stop: tabState
            function navOnFocus() { root.tab = t.index }
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.preferredWidth: 1

            Item {
              anchors.fill: parent
              property real radius: Math.max(4, Tk.rounding.medium - Tk.px(3))
              StateLayer { id: tabState; showFocus: false; color: t.current ? Colours.m3primary : Colours.m3onSurface; onClicked: root.tab = t.index }
            }
            Row {
              anchors.centerIn: parent
              spacing: Tk.spacing.extraSmall + 2
              MIcon {
                id: tIcon
                anchors.verticalCenter: parent.verticalCenter
                text: t.modelData.icon
                size: Math.max(14, Tk.iconSize.small)
                fill: t.current ? 1 : 0
                color: t.current ? (Colours.light ? Colours.m3onSurface : Colours.m3primary) : Colours.m3onSurfaceVariant
                Behavior on fill { Anim { type: "effects" } }
              }
              MText {
                id: tLabel
                anchors.verticalCenter: parent.verticalCenter
                text: t.modelData.text
                font.pointSize: Tk.label.large
                weight: t.current ? Font.DemiBold : Font.Medium
                color: t.current ? Colours.m3onSurface : Colours.m3onSurfaceVariant
              }
            }
          }
        }
      }
    }
    WheelHandler {
      onWheel: e => root.tab = Math.max(0, Math.min(root.tabs.length - 1, root.tab + (e.angleDelta.y < 0 ? 1 : -1)))
    }
  }

  // -------------------------------------------------------------- pages
  // Caelestia dashboard/Content.qml: pages sit side by side in a rounded
  // clip and can be dragged sideways; past a tenth of a page it snaps on.
  ClippingRectangle {
    id: viewWrapper
    x: root.margins
    y: tabBar.y + tabBar.implicitHeight + root.margins
    width: root.width - root.margins * 2
    height: root.height - y - root.margins
    radius: Tk.rounding.large
    color: "transparent"

    Flickable {
      id: view
      anchors.fill: parent
      flickableDirection: Flickable.HorizontalFlick
      contentWidth: strip.implicitWidth
      contentHeight: strip.implicitHeight
      contentX: root.page.x
      Behavior on contentX { Anim {} }
      // How far the strip still has to slide: the cursor aims at the page
      // where it will settle, not where it is mid-animation.
      readonly property real navShiftX: contentX - root.page.x
      onContentXChanged: {
        if (!moving) return
        const dx = contentX - root.page.x
        if (dx > root.page.implicitWidth / 2) root.tab = Math.min(root.tab + 1, root.tabs.length - 1)
        else if (dx < -root.page.implicitWidth / 2) root.tab = Math.max(root.tab - 1, 0)
      }
      onDragEnded: {
        const dx = contentX - root.page.x
        if (dx > root.page.implicitWidth / 10) root.tab = Math.min(root.tab + 1, root.tabs.length - 1)
        else if (dx < -root.page.implicitWidth / 10) root.tab = Math.max(root.tab - 1, 0)
        else contentX = Qt.binding(() => root.page.x)
      }

      Row {
        id: strip
        spacing: 0
        Dash { id: dash; visible: root.cfg.tabs.dashboard || root.tabs[0].id === "dashboard" }
        MediaTab { id: media; visible: root.cfg.tabs.media; active: root.active && root.page === media }
        PerfTab { id: perf; visible: root.cfg.tabs.performance; active: root.active && root.page === perf }
        WeatherTab { id: weather; visible: root.cfg.tabs.weather; active: root.active && root.page === weather }
      }
    }
  }

  component Card: Rectangle {
    color: Colours.light
      ? Colours.palette.m3surfaceContainer
      : Qt.alpha(Colours.palette.m3surfaceContainerLowest, 0.56)
    radius: Tk.rounding.large
    border.width: 1
    border.color: Colours.light
      ? Qt.alpha(Colours.m3onSurface, 0.10)
      : Qt.alpha(Colours.m3primary, 0.12)
  }

  // ============================================================ Dashboard
  component Dash: GridLayout {
    rowSpacing: Tk.spacing.medium
    columnSpacing: Tk.spacing.medium

    // Weather
    Card {
      Layout.row: 0; Layout.column: 0; Layout.columnSpan: 2
      Layout.preferredWidth: Tk.sizes.weatherWidth
      Layout.preferredHeight: wRow.implicitHeight + Tk.padding.largeIncreased * 2
      Row {
        id: wRow
        anchors.centerIn: parent
        spacing: Tk.spacing.largeIncreased
        MIcon { anchors.verticalCenter: parent.verticalCenter; animate: true; text: Sys.weatherIcon; color: Colours.m3primary; size: Tk.iconSize.extraLarge * 1.45 }
        Column {
          anchors.verticalCenter: parent.verticalCenter
          spacing: 2
          MText { anchors.horizontalCenter: parent.horizontalCenter; animate: true; text: Sys.temp; color: Colours.m3onSurface; font.pointSize: Tk.headline.medium; weight: Font.DemiBold }
          MText { anchors.horizontalCenter: parent.horizontalCenter; animate: true; text: Sys.weatherDesc; color: Colours.m3onSurfaceVariant; font.pointSize: Tk.label.large; width: Math.min(implicitWidth, Tk.sizes.weatherWidth - Tk.iconSize.extraLarge * 1.6 - Tk.spacing.largeIncreased - Tk.padding.extraLargeIncreased); elide: Text.ElideRight; wrapMode: Text.WordWrap; maximumLineCount: 2; horizontalAlignment: Text.AlignHCenter }
        }
      }
    }

    // User
    Card {
      Layout.row: 0; Layout.column: 2; Layout.columnSpan: 3
      Layout.preferredWidth: Tk.sizes.userWidth
      Layout.fillHeight: true
      UserCard { anchors.fill: parent; anchors.margins: Tk.padding.large }
    }

    // Media
    Card {
      Layout.row: 0; Layout.column: 5; Layout.rowSpan: 2
      Layout.preferredWidth: Tk.sizes.mediaWidth
      Layout.fillHeight: true
      MediaCard { anchors.fill: parent }
    }

    // Date / time
    Card {
      Layout.row: 1; Layout.column: 0
      Layout.preferredWidth: Tk.sizes.dateTimeWidth
      Layout.fillHeight: true
      ColumnLayout {
        anchors.centerIn: parent
        spacing: Tk.px(6)
        MText { Layout.alignment: Qt.AlignHCenter; text: Sys.hour(clock.date); color: Colours.m3onSurface; font.family: Tk.clock; font.pointSize: Tk.font(30); weight: Font.DemiBold }
        Rectangle {
          Layout.alignment: Qt.AlignHCenter
          width: Tk.px(24)
          height: 1
          color: Qt.alpha(Colours.m3primary, 0.45)
        }
        MText { Layout.alignment: Qt.AlignHCenter; text: Qt.formatTime(clock.date, "mm"); color: Colours.m3primary; font.family: Tk.clock; font.pointSize: Tk.font(30); weight: Font.DemiBold }
        MText { visible: root.cfg.clockSeconds; Layout.alignment: Qt.AlignHCenter; text: Qt.formatTime(clock.date, "ss"); color: Colours.m3onSurfaceVariant; font.family: Tk.mono; font.pointSize: Tk.label.large; weight: Font.Medium }
        MText { visible: root.h12; Layout.alignment: Qt.AlignHCenter; text: Qt.formatTime(clock.date, "AP"); color: Colours.m3onSurfaceVariant; font.family: Tk.mono; font.pointSize: Tk.label.small; weight: Font.DemiBold; font.letterSpacing: 1.0 }
      }
    }

    // Calendar
    Card {
      Layout.row: 1; Layout.column: 1; Layout.columnSpan: 3
      Layout.fillWidth: true
      Layout.preferredHeight: cal.implicitHeight + Tk.padding.large * 2
      Calendar { id: cal; anchors.fill: parent; anchors.margins: Tk.padding.large }
    }

    // Resources
    Card {
      Layout.row: 1; Layout.column: 4
      Layout.preferredWidth: resCol.implicitWidth + Tk.padding.large * 2
      Layout.fillHeight: true
      ColumnLayout {
        id: resCol
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top; anchors.bottom: parent.bottom
        anchors.margins: Tk.padding.large
        spacing: Tk.spacing.medium
        Resource { icon: "memory"; value: Sys.cpu }
        Resource { icon: "memory_alt"; value: Sys.mem; fgColour: Colours.m3tertiary }
        Resource { icon: "hard_disk"; value: Sys.disk; fgColour: Colours.m3secondary }
      }
    }
  }

  component Resource: CircularProgress {
    property string icon
    Layout.fillHeight: true
    implicitSize: height
    implicitWidth: height
    strokeWidth: Tk.sizes.resourceProgressThickness
    MIcon { anchors.centerIn: parent; text: parent.icon; size: Tk.iconSize.large; color: parent.fgColour }
  }

  // Clean editorial user card: crisp avatar, session label, and uptime.
  component UserCard: RowLayout {
    id: uc
    spacing: Tk.spacing.medium

    Rectangle {
      id: pfpBox
      Layout.preferredWidth: Math.min(Tk.px(64), uc.height)
      Layout.preferredHeight: Layout.preferredWidth
      Layout.alignment: Qt.AlignVCenter
      radius: Tk.rounding.medium
      color: Colours.light
        ? Qt.alpha(Colours.m3onSurface, 0.06)
        : Qt.alpha(Colours.m3primary, 0.10)
      border.width: 1
      border.color: Colours.light
        ? Qt.alpha(Colours.m3onSurface, 0.12)
        : Qt.alpha(Colours.m3primary, 0.24)
      clip: true

      Image {
        id: pfp
        anchors.fill: parent
        anchors.margins: 1
        source: "file://" + Quickshell.env("HOME") + "/.face"
        fillMode: Image.PreserveAspectCrop
        sourceSize.width: Tk.px(256); sourceSize.height: Tk.px(256)
        cache: false
        layer.enabled: pfp.status === Image.Ready
        layer.effect: ShaderMaskEffect { maskItem: pfpMask }
      }
      Rectangle { id: pfpMask; anchors.fill: parent; anchors.margins: 1; radius: Math.max(4, pfpBox.radius - 1); visible: false }
      ColouredIcon {
        anchors.centerIn: parent
        visible: pfp.status !== Image.Ready
        implicitSize: Tk.sizes.logoSize
        source: "file://" + root.host.omarchyPath + "/icon.png"
        colour: Colours.m3primary
      }
    }

    ColumnLayout {
      Layout.fillWidth: true
      Layout.alignment: Qt.AlignVCenter
      spacing: Tk.px(4)

      RowLayout {
        spacing: Tk.spacing.extraSmall + 2
        MText {
          text: Quickshell.env("USER") || "omarchy"
          font.pointSize: Tk.title.small
          weight: Font.DemiBold
          color: Colours.m3onSurface
          elide: Text.ElideRight
        }
        Rectangle {
          radius: Tk.rounding.extraSmall + 2
          color: Qt.alpha(Colours.m3primary, 0.14)
          border.width: 1
          border.color: Qt.alpha(Colours.m3primary, 0.28)
          implicitWidth: wmLabel.implicitWidth + Tk.px(10)
          implicitHeight: wmLabel.implicitHeight + Tk.px(4)
          MText {
            id: wmLabel
            anchors.centerIn: parent
            text: "HYPRLAND"
            font.family: Tk.mono
            font.pointSize: Math.max(8, Tk.label.small - 1)
            font.letterSpacing: 0.7
            weight: Font.DemiBold
            color: Colours.m3primary
          }
        }
      }

      RowLayout {
        spacing: Tk.px(5)
        MIcon { text: "schedule"; size: Math.max(12, Tk.iconSize.small - 2); color: Colours.m3onSurfaceVariant }
        MText {
          Layout.fillWidth: true
          text: "up " + Sys.uptime
          font.family: Tk.mono
          font.pointSize: Tk.label.medium
          color: Colours.m3onSurfaceVariant
          elide: Text.ElideRight
        }
      }
    }
  }

  // Calendar with a sunny "today" marker; wheel changes month.
  component Calendar: ColumnLayout {
    id: calRoot
    property date shown: new Date(clock.date.getFullYear(), clock.date.getMonth(), 1)
    readonly property int month: shown.getMonth()
    readonly property int year: shown.getFullYear()
    readonly property bool isCurrent: month === clock.date.getMonth() && year === clock.date.getFullYear()
    spacing: Tk.spacing.extraSmall
    // Caelestia dash/Calendar.qml: the month slides out one way and the new
    // one slides in from the other.
    property date target: shown
    readonly property int animDirection: target > shown ? -1 : 1
    property real animTranslate
    property real animOpacity: 1
    function step(n) { shown = new Date(target.getFullYear(), target.getMonth() + n, 1) }
    onShownChanged: target = shown
    Anim { id: trOutAnim; running: false; target: calRoot; property: "animTranslate"; to: Tk.padding.extraLarge * calRoot.animDirection; type: "fastSpatial" }
    Behavior on shown {
      SequentialAnimation {
        ParallelAnimation {
          ScriptAction { script: Qt.callLater(() => trOutAnim.start()) }
          Anim { target: calRoot; property: "animOpacity"; to: 0; type: "fastEffects" }
        }
        ScriptAction { script: { trOutAnim.complete(); calRoot.animTranslate = Tk.padding.extraLarge * -calRoot.animDirection } }
        PropertyAction {}
        ParallelAnimation {
          Anim { target: calRoot; property: "animTranslate"; to: 0; type: "spatial" }
          Anim { target: calRoot; property: "animOpacity"; to: 1; type: "effects" }
        }
      }
    }
    Connections { target: root; function onActiveChanged() { if (root.active) calRoot.shown = new Date(clock.date.getFullYear(), clock.date.getMonth(), 1) } }

    RowLayout {
      Layout.fillWidth: true
      spacing: Tk.spacing.extraSmall
      IconButton { type: "text"; icon: "chevron_left"; iconSize: Tk.iconSize.small; iconWeight: Font.Bold; padding: Tk.padding.small; onClicked: calRoot.step(-1) }
      Item {
        Layout.fillWidth: true
        implicitHeight: monthLabel.implicitHeight + Tk.padding.extraSmall * 2
        property real radius: height / 2
        StateLayer { color: Colours.m3primary; disabled: calRoot.isCurrent; onClicked: calRoot.shown = new Date(clock.date.getFullYear(), clock.date.getMonth(), 1) }
        MText {
          id: monthLabel
          opacity: calRoot.animOpacity
          transform: Translate { x: calRoot.animTranslate }
          anchors.centerIn: parent
          text: Qt.formatDate(calRoot.shown, "MMMM yyyy")
          color: Colours.m3onSurface
          font.pointSize: Tk.title.small
          weight: Font.DemiBold
          font.letterSpacing: 0.2
        }
      }
      IconButton { type: "text"; icon: "chevron_right"; iconSize: Tk.iconSize.small; iconWeight: Font.Bold; padding: Tk.padding.small; onClicked: calRoot.step(1) }
    }
    Rectangle {
      Layout.fillWidth: true
      Layout.bottomMargin: Tk.px(2)
      height: 1
      color: Colours.light
        ? Qt.alpha(Colours.m3onSurface, 0.08)
        : Qt.alpha(Colours.m3primary, 0.12)
    }
    Grid {
      id: grid
      Layout.fillWidth: true
      opacity: calRoot.animOpacity
      transform: Translate { x: calRoot.animTranslate }
      columns: 7
      columnSpacing: Tk.px(3)
      rowSpacing: Tk.px(3)
      readonly property real cellW: (width - columnSpacing * 6) / 7
      readonly property int offset: (calRoot.shown.getDay() + 6) % 7
      readonly property int days: new Date(calRoot.year, calRoot.month + 1, 0).getDate()
      readonly property int prevDays: new Date(calRoot.year, calRoot.month, 0).getDate()
      readonly property int rows: Math.ceil((offset + days) / 7)
      Repeater {
        model: ["MON", "TUE", "WED", "THU", "FRI", "SAT", "SUN"]
        MText {
          required property string modelData
          required property int index
          width: grid.cellW
          height: implicitHeight + Tk.px(4)
          horizontalAlignment: Text.AlignHCenter
          text: modelData
          font.family: Tk.mono
          font.pointSize: Math.max(8, Tk.label.small - 1)
          font.letterSpacing: 0.6
          weight: Font.DemiBold
          color: index >= 5 ? Colours.m3primary : Colours.m3onSurfaceVariant
          opacity: index >= 5 ? 0.85 : 0.68
        }
      }
      Repeater {
        model: grid.rows * 7
        Item {
          id: dayCell
          required property int index
          readonly property int day: index - grid.offset + 1
          readonly property bool inMonth: day >= 1 && day <= grid.days
          readonly property int shownDay: inMonth ? day : day < 1 ? grid.prevDays + day : day - grid.days
          readonly property bool today: inMonth && calRoot.isCurrent && day === clock.date.getDate()
          readonly property bool weekend: index % 7 >= 5
          width: grid.cellW
          height: dayText.implicitHeight + Tk.padding.small + 2
          HoverHandler { id: dayHover }
          Rectangle {
            visible: dayCell.today || (dayHover.hovered && dayCell.inMonth)
            anchors.centerIn: parent
            width: Math.min(parent.width - 2, parent.height)
            height: parent.height - 2
            radius: Tk.rounding.small
            color: dayCell.today
              ? Colours.m3primary
              : Qt.alpha(Colours.m3onSurface, 0.08)
            border.width: dayCell.today ? 0 : 1
            border.color: Qt.alpha(Colours.m3primary, 0.22)
          }
          MText {
            id: dayText
            anchors.centerIn: parent
            text: dayCell.shownDay
            font.family: Tk.clock
            font.pointSize: Tk.label.large
            weight: dayCell.today ? Font.Bold : (dayCell.inMonth ? Font.Medium : Font.Normal)
            color: dayCell.today
              ? Colours.m3onPrimary
              : (dayCell.weekend && dayCell.inMonth ? Colours.m3primary : Colours.m3onSurface)
            opacity: dayCell.inMonth ? 1 : 0.28
          }
        }
      }
    }
    WheelHandler { onWheel: e => calRoot.step(e.angleDelta.y > 0 ? -1 : 1) }
  }

  // Media card: cover art inside a 180° progress arc, then titles, controls, bongo cat.
  component MediaCard: Item {
    id: mc
    property real progress: root.player && root.player.length > 0 ? (root.player.position % root.player.length) / root.player.length : 0
    Behavior on progress { Anim { type: "standardLarge" } }
    Timer { running: root.active && root.player && root.player.isPlaying; interval: Config.o.services.mediaUpdateInterval; repeat: true; triggeredOnStart: true; onTriggered: root.player.positionChanged() }

    CircularProgress {
      id: prog
      anchors.centerIn: cover
      implicitSize: cover.width + Tk.spacing.extraSmall + thickness * 2
      width: implicitSize; height: implicitSize
      strokeWidth: Tk.sizes.mediaProgressThickness
      sweepAngle: Tk.sizes.mediaProgressSweep
      startAngle: -90 - sweepAngle / 2
      value: mc.progress
      wavy: true
      waveFrequency: 8
      waveDuration: 2000
      wavePaused: !(root.player && root.player.isPlaying)
    }
    Rectangle {
      id: cover
      anchors.top: parent.top; anchors.left: parent.left; anchors.right: parent.right
      anchors.margins: Tk.padding.medium + Tk.spacing.extraSmall + prog.thickness
      height: width
      radius: width / 2
      color: Colours.m3surfaceContainerHigh
      clip: true
      MIcon { anchors.centerIn: parent; text: "art_track"; size: Tk.iconSize.extraLarge; color: Colours.m3onSurfaceVariant; visible: art.status !== Image.Ready }
      Image {
        id: art
        anchors.fill: parent
        source: root.player && root.player.trackArtUrl ? root.player.trackArtUrl : ""
        fillMode: Image.PreserveAspectCrop
        sourceSize.width: Tk.px(256); sourceSize.height: Tk.px(256)
        layer.enabled: true
        layer.effect: ShaderMaskEffect { maskItem: coverMask }
      }
      Rectangle { id: coverMask; anchors.fill: parent; radius: width / 2; visible: false }
    }
    Column {
      id: info
      anchors.top: cover.bottom
      anchors.topMargin: Tk.spacing.medium
      anchors.left: parent.left; anchors.right: parent.right
      spacing: Tk.spacing.small
      MText { width: parent.width - Tk.padding.extraLargeIncreased; anchors.horizontalCenter: parent.horizontalCenter; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight; animate: true
        text: root.player ? (root.player.trackTitle || "Unknown title") : "No media"; color: Colours.m3primary; font.pointSize: Tk.title.small; weight: Font.Medium }
      MText { width: parent.width - Tk.padding.extraLargeIncreased; anchors.horizontalCenter: parent.horizontalCenter; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight; animate: true
        text: root.player ? (root.player.trackAlbum || "Unknown album") : "No media"; color: Colours.m3outline }
      MText { width: parent.width - Tk.padding.extraLargeIncreased; anchors.horizontalCenter: parent.horizontalCenter; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight; animate: true
        text: root.player ? (root.player.trackArtist || "Unknown artist") : "No media"; color: Colours.m3secondary }
      // Caelestia dash/Media.qml: a ButtonRow, so a pressed button bulges.
      Item { width: 1; height: Tk.spacing.medium - Tk.spacing.small }
      ButtonRow {
        width: parent.width - Tk.padding.large * 2
        implicitHeight: playBtn.implicitHeight
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: Tk.spacing.extraSmall
        IconButton { type: "tonal"; icon: "skip_previous"; shapeMorph: true; disabled: !root.player || !root.player.canGoPrevious; onClicked: root.player.previous() }
        IconButton {
          id: playBtn
          fillWidth: true
          shapeMorph: true
          icon: root.player && root.player.isPlaying ? "pause" : "play_arrow"
          toggle: true; checked: root.player ? root.player.isPlaying : false
          disabled: !root.player || !root.player.canTogglePlaying
          onClicked: root.player.togglePlaying()
        }
        IconButton { type: "tonal"; icon: "skip_next"; shapeMorph: true; disabled: !root.player || !root.player.canGoNext; onClicked: root.player.next() }
      }
    }
  }
}
