import QtQuick
import QtQuick.Layouts
import Quickshell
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

  readonly property var cfg: Config.o.background.widgets
  readonly property real wScale: Math.max(0.6, Math.min(1.5, cfg.scale))
  readonly property int cardWidth: Math.round(272 * wScale)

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
    Colours.m3outlineVariant.r, Colours.m3outlineVariant.g, Colours.m3outlineVariant.b,
    Colours.light ? 0.55 : 0.38
  )
  readonly property color trackColor: Qt.rgba(
    ink.r, ink.g, ink.b, Colours.light ? 0.12 : 0.14
  )

  // Only poll /proc when the vitals card is actually enabled.
  property bool _resHeld: false
  function syncResourcesWanted() {
    const want = !!cfg.vitals
    if (want && !_resHeld) {
      Sys.resourcesWanted += 1
      _resHeld = true
    } else if (!want && _resHeld) {
      Sys.resourcesWanted = Math.max(0, Sys.resourcesWanted - 1)
      _resHeld = false
    }
  }
  Component.onCompleted: syncResourcesWanted()
  Component.onDestruction: {
    if (_resHeld) {
      Sys.resourcesWanted = Math.max(0, Sys.resourcesWanted - 1)
      _resHeld = false
    }
  }
  Connections {
    target: root.cfg
    function onVitalsChanged() { root.syncResourcesWanted() }
  }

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

  function fmtPos(sec) {
    const s = Math.max(0, Math.floor(sec || 0))
    const m = Math.floor(s / 60)
    const r = s % 60
    return m + ":" + (r < 10 ? "0" : "") + r
  }

  // Active MPRIS player (media card auto-hides when nothing is playing/queued).
  readonly property var player: Sys.player
  readonly property bool showMediaCard: cfg.media && !!player
  readonly property bool mediaPlaying: !!(player && player.isPlaying)

  Timer {
    interval: 1000
    running: root.showMediaCard && root.mediaPlaying
    repeat: true
    onTriggered: if (root.player) root.player.positionChanged()
  }

  implicitWidth: stack.implicitWidth
  implicitHeight: stack.implicitHeight

  ColumnLayout {
    id: stack
    anchors.fill: parent
    spacing: Math.round(10 * root.wScale)

    // =========================================================== 1. Weather
    WidgetCard {
      visible: root.cfg.weather
      Layout.preferredWidth: root.cardWidth
      Layout.fillWidth: true
      widgetStyle: root.cfg.style
      plateOpacity: root.cfg.background.opacity
      shadowEnabled: root.cfg.shadow.enabled
      shadowOpacity: root.cfg.shadow.opacity
      shadowBlur: root.cfg.shadow.blur
      widgetScale: root.wScale

      ColumnLayout {
        anchors.fill: parent
        spacing: Math.round(10 * root.wScale)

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

      // Click weather card to refresh forecast manually.
      MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: if (!Sys.weatherProbe.running) Sys.weatherProbe.running = true
      }
    }

    // ===================================================== 2. System vitals
    WidgetCard {
      visible: root.cfg.vitals
      Layout.preferredWidth: root.cardWidth
      Layout.fillWidth: true
      widgetStyle: root.cfg.style
      plateOpacity: root.cfg.background.opacity
      shadowEnabled: root.cfg.shadow.enabled
      shadowOpacity: root.cfg.shadow.opacity
      shadowBlur: root.cfg.shadow.blur
      widgetScale: root.wScale

      component VitalRing: RowLayout {
        property string label: ""
        property real value: 0
        property color ringColor: root.accent
        property string valueText: Math.round(Math.max(0, Math.min(1, value)) * 100) + "%"
        property string badge: ""

        Layout.fillWidth: true
        spacing: Math.round(7 * root.wScale)

        Item {
          width: Math.round(34 * root.wScale)
          height: width

          CircularProgress {
            anchors.fill: parent
            implicitSize: parent.width
            value: Math.max(0, Math.min(1, parent.parent.value))
            strokeWidth: Math.max(2, Math.round(3 * root.wScale))
            spacing: 0
            hasEndIndicator: false
            fgColour: parent.parent.ringColor
            bgColour: root.trackColor
          }

          MText {
            anchors.centerIn: parent
            text: parent.parent.badge !== ""
              ? parent.parent.badge
              : Math.round(Math.max(0, Math.min(1, parent.parent.value)) * 100)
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
            text: parent.label
            font.pointSize: Math.max(6, Math.round(7.5 * root.wScale))
            font.letterSpacing: 1.2
            weight: Font.DemiBold
            color: root.inkMuted
          }
          MText {
            text: parent.valueText
            font.pointSize: Math.max(6, Math.round(9.5 * root.wScale))
            weight: Font.Medium
            color: root.ink
          }
        }
      }

      ColumnLayout {
        anchors.fill: parent
        spacing: Math.round(10 * root.wScale)

        RowLayout {
          Layout.fillWidth: true
          spacing: Math.round(6 * root.wScale)

          VitalRing {
            label: "CPU"
            value: Sys.cpu
            ringColor: Sys.cpu > 0.85 ? Colours.m3error : root.accent
            valueText: Sys.cpuTemp > 0 ? Math.round(Sys.cpuTemp) + "°" : Math.round(Sys.cpu * 100) + "%"
          }

          VitalRing {
            label: "MEM"
            value: Sys.mem
            ringColor: Sys.mem > 0.85 ? Colours.m3error : root.accentAlt
            valueText: Sys.memTotalGb > 0 ? Sys.memUsedGb.toFixed(1) + "G" : Math.round(Sys.mem * 100) + "%"
          }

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
            text: (Sys.downSpeed > 1024 ? "↓ " + Sys.fmtBytes(Sys.downSpeed, true) : (Sys.wifi && Sys.ssid ? Sys.ssid : (Sys.ethernet ? "Ethernet" : "Offline")))
            font.pointSize: Math.max(6, Math.round(8.5 * root.wScale))
            color: root.inkMuted
            elide: Text.ElideRight
          }
        }
      }
    }

    // ============================================== 3. Now Playing (auto-hide)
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
      padY: Math.round(11 * root.wScale)

      ColumnLayout {
        anchors.fill: parent
        spacing: Math.round(9 * root.wScale)

        RowLayout {
          Layout.fillWidth: true
          spacing: Math.round(10 * root.wScale)

          CoverArt {
            width: Math.round(40 * root.wScale)
            height: width
            Layout.preferredWidth: width
            Layout.preferredHeight: height
            source: root.player && root.player.trackArtUrl ? root.player.trackArtUrl : ""
            playing: root.mediaPlaying
            shapeName: "cookie12"
          }

          ColumnLayout {
            Layout.fillWidth: true
            spacing: Math.round(1 * root.wScale)

            MText {
              Layout.fillWidth: true
              text: root.player && root.player.trackTitle ? root.player.trackTitle : Sys.playerName(root.player)
              font.pointSize: Math.max(7, Math.round(10.5 * root.wScale))
              weight: Font.DemiBold
              color: root.ink
              elide: Text.ElideRight
              animate: true
            }
            MText {
              Layout.fillWidth: true
              text: root.player && root.player.trackArtist ? root.player.trackArtist : Sys.playerName(root.player)
              font.pointSize: Math.max(6, Math.round(9 * root.wScale))
              color: root.inkMuted
              elide: Text.ElideRight
              animate: true
            }
          }

          // Compact inline transport controls
          RowLayout {
            spacing: Math.round(2 * root.wScale)

            Item {
              width: Math.round(22 * root.wScale); height: width
              MIcon {
                anchors.centerIn: parent
                text: "skip_previous"
                size: Math.round(16 * root.wScale)
                color: prevMa.containsMouse ? root.accent : root.inkMuted
              }
              MouseArea {
                id: prevMa
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: if (root.player && root.player.canGoPrevious) root.player.previous()
              }
            }

            Rectangle {
              width: Math.round(26 * root.wScale); height: width
              radius: width / 2
              color: playMa.containsMouse ? root.accent : Qt.rgba(root.accent.r, root.accent.g, root.accent.b, Colours.light ? 0.16 : 0.22)
              Behavior on color { CAnim {} }

              MIcon {
                anchors.centerIn: parent
                text: root.mediaPlaying ? "pause" : "play_arrow"
                fill: 1
                size: Math.round(16 * root.wScale)
                color: playMa.containsMouse ? Colours.m3onPrimary : root.accent
              }
              MouseArea {
                id: playMa
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: if (root.player && root.player.canTogglePlaying) root.player.togglePlaying()
              }
            }

            Item {
              width: Math.round(22 * root.wScale); height: width
              MIcon {
                anchors.centerIn: parent
                text: "skip_next"
                size: Math.round(16 * root.wScale)
                color: nextMa.containsMouse ? root.accent : root.inkMuted
              }
              MouseArea {
                id: nextMa
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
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
    }
  }
}
