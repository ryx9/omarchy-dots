import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Effects
import QtQuick.Window
import "../.."

// Sidebar drawer (Caelestia modules/sidebar): a rounded surfaceContainerLow
// card holding the notification dock, with a hairline under it where the
// utilities drawer attaches. The drawer background is drawn by the shader.
Item {
  id: root

  property var host
  property var scope
  property bool active: false

  // The frame already supplies `border` of the inset on top and right (left,
  // with a right-hand bar, which puts the drawer on the left).
  readonly property real edgePad: Math.max(0, Tk.padding.large - Tk.border)
  readonly property bool mirror: !!scope && scope.mirror
  // A bottom bar puts the utilities above this drawer: the frame is then under
  // it, and the hairline where the two join is over it.
  readonly property bool flip: !!scope && scope.flipV

  // Keys (ScreenScope's drawer cursor): d toggles do not disturb, Shift+X
  // clears everything the way the clear-all button does.
  readonly property var navRoots: [root]
  function navText(t) { if (t === "d") NotifService.toggleDnd() }
  function navClearAll() { if (NotifService.count > 0) clearTimer.start() }

  Item {
    id: content
    anchors.top: parent.top
    anchors.bottom: parent.bottom
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.leftMargin: root.mirror ? root.edgePad : Tk.padding.large
    anchors.topMargin: root.flip ? 0 : root.edgePad
    anchors.bottomMargin: root.flip ? root.edgePad : 0
    anchors.rightMargin: root.mirror ? Tk.padding.large : root.edgePad

    ColumnLayout {
      anchors.fill: parent
      spacing: Tk.spacing.medium

      Rectangle {
        visible: root.flip
        Layout.bottomMargin: Tk.padding.large - Tk.spacing.medium
        Layout.fillWidth: true
        implicitHeight: 1
        color: Colours.layer(Colours.m3outlineVariant)
      }

      Rectangle {
        Layout.fillWidth: true
        Layout.fillHeight: true
        radius: Tk.rounding.large
        color: Colours.light
          ? Colours.palette.m3surfaceContainer
          : Qt.alpha(Colours.palette.m3surfaceContainerLowest, 0.52)
        border.width: 1
        border.color: Colours.light
          ? Qt.alpha(Colours.m3onSurface, 0.10)
          : Qt.alpha(Colours.m3primary, 0.12)

        NotifDock {
          anchors.fill: parent
          anchors.margins: Tk.padding.medium
        }
      }

      Rectangle {
        visible: !root.flip
        Layout.topMargin: Tk.padding.large - Tk.spacing.medium
        Layout.fillWidth: true
        implicitHeight: 1
        color: Colours.layer(Colours.m3outlineVariant)
      }
    }
  }

  // Notification dock (Caelestia sidebar/NotifDock.qml + NotifDockList.qml).
  component NotifDock: Item {
    id: dock
    readonly property int notifCount: NotifService.count
    // Off until the first sync, so opening the sidebar doesn't animate every
    // group in (Caelestia's list is already populated by then).
    property bool populated: false

    // Groups keyed by app name, like Caelestia's ScriptModel over app names:
    // a group keeps its delegate while its notifications change, moves when a
    // newer notification reorders it, and is marked `closing` (animated out,
    // then removed) instead of vanishing.
    ListModel { id: apps }
    function indexOf(app) {
      for (let i = 0; i < apps.count; i++) if (apps.get(i).app === app) return i
      return -1
    }
    function sync() {
      const want = NotifService.groups.map(g => g.app)
      for (let i = 0; i < apps.count; i++) {
        const gone = want.indexOf(apps.get(i).app) === -1
        if (apps.get(i).closing !== gone) apps.setProperty(i, "closing", gone)
      }
      let pos = 0
      for (const app of want) {
        while (pos < apps.count && apps.get(pos).closing) pos++
        const idx = indexOf(app)
        if (idx === -1) apps.insert(pos, { app: app, closing: false })
        else if (idx !== pos) apps.move(idx, pos, 1)
        pos++
      }
      populated = true
    }
    function remove(app) {
      const i = indexOf(app)
      if (i !== -1 && apps.get(i).closing) apps.remove(i)
    }
    Connections { target: NotifService; function onGroupsChanged() { dock.sync() } }
    Component.onCompleted: sync()

    Item {
      id: title
      anchors.top: parent.top
      anchors.left: parent.left
      anchors.right: parent.right
      anchors.margins: Tk.padding.extraSmall
      implicitHeight: Math.max(Tk.px(26), titleRow.implicitHeight)
      height: implicitHeight

      RowLayout {
        id: titleRow
        anchors.fill: parent
        spacing: Tk.spacing.small

        MText {
          text: "NOTIFICATIONS"
          color: Colours.m3onSurfaceVariant
          font.family: Tk.mono
          font.pointSize: Tk.label.small
          font.letterSpacing: 1.0
          weight: Font.DemiBold
        }

        Rectangle {
          visible: dock.notifCount > 0
          radius: Tk.rounding.full
          color: Qt.alpha(Colours.m3primary, 0.16)
          border.width: 1
          border.color: Qt.alpha(Colours.m3primary, 0.32)
          implicitWidth: Math.max(Tk.px(20), countText.implicitWidth + Tk.px(10))
          implicitHeight: Tk.px(18)

          MText {
            id: countText
            anchors.centerIn: parent
            text: String(dock.notifCount)
            color: Colours.m3primary
            font.family: Tk.mono
            font.pointSize: Math.max(8, Tk.label.small - 1)
            weight: Font.DemiBold
          }
        }

        Item { Layout.fillWidth: true }

        // Quiet inline clear-all action right in the header (no floating FAB)
        Rectangle {
          id: headerClear
          visible: dock.notifCount > 0
          implicitWidth: clearRow.implicitWidth + Tk.px(14)
          implicitHeight: Tk.px(22)
          radius: Tk.rounding.small
          color: clearMouse.containsMouse ? Qt.alpha(Colours.m3error, 0.14) : Qt.alpha(Colours.m3onSurface, 0.05)
          border.width: 1
          border.color: clearMouse.containsMouse ? Qt.alpha(Colours.m3error, 0.42) : Qt.alpha(Colours.m3onSurface, 0.10)
          Behavior on color { CAnim {} }
          Behavior on border.color { CAnim {} }

          Row {
            id: clearRow
            anchors.centerIn: parent
            spacing: Tk.px(4)
            MIcon {
              anchors.verticalCenter: parent.verticalCenter
              text: "clear_all"
              size: Math.max(12, Tk.iconSize.small - 2)
              color: clearMouse.containsMouse ? Colours.m3error : Colours.m3onSurfaceVariant
            }
            MText {
              anchors.verticalCenter: parent.verticalCenter
              text: "Clear"
              font.pointSize: Tk.label.small
              weight: Font.Medium
              color: clearMouse.containsMouse ? Colours.m3error : Colours.m3onSurfaceVariant
            }
          }
          MouseArea {
            id: clearMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: clearTimer.start()
          }
        }
      }
    }

    Rectangle {
      anchors.left: parent.left
      anchors.right: parent.right
      anchors.top: title.bottom
      anchors.topMargin: Tk.px(6)
      height: 1
      color: Colours.light
        ? Qt.alpha(Colours.m3onSurface, 0.08)
        : Qt.alpha(Colours.m3primary, 0.10)
    }

    // The list is clipped to a rounded rect, as Caelestia's ClippingRectangle.
    Item {
      id: clipRect
      anchors.left: parent.left
      anchors.right: parent.right
      anchors.top: title.bottom
      anchors.bottom: parent.bottom
      anchors.topMargin: Tk.spacing.medium + Tk.px(4)

      layer.enabled: true
      layer.effect: MultiEffect {
        maskEnabled: true
        maskSource: clipMask
        maskThresholdMin: 0.5
        maskSpreadAtMin: 1
      }
      Rectangle {
        id: clipMask
        anchors.fill: parent
        radius: Tk.rounding.medium
        visible: false
        layer.enabled: true
      }

      // Minimal editorial empty state
      Loader {
        anchors.centerIn: parent
        active: opacity > 0
        opacity: dock.notifCount > 0 ? 0 : 1
        Behavior on opacity { Anim { type: "standardExtraLarge" } }

        sourceComponent: ColumnLayout {
          spacing: Tk.spacing.small

          Rectangle {
            Layout.alignment: Qt.AlignHCenter
            width: Tk.px(44)
            height: Tk.px(44)
            radius: width / 2
            color: Colours.light ? Qt.alpha(Colours.m3onSurface, 0.04) : Qt.alpha(Colours.m3primary, 0.07)
            border.width: 1
            border.color: Colours.light ? Qt.alpha(Colours.m3onSurface, 0.10) : Qt.alpha(Colours.m3primary, 0.18)

            MIcon {
              anchors.centerIn: parent
              text: "notifications_none"
              size: Tk.iconSize.large
              color: Colours.m3onSurfaceVariant
            }
          }

          MText {
            Layout.alignment: Qt.AlignHCenter
            text: "All caught up"
            color: Colours.m3onSurface
            font.pointSize: Tk.body.medium
            weight: Font.Medium
          }

          MText {
            Layout.alignment: Qt.AlignHCenter
            text: "No new notifications"
            color: Colours.m3outline
            font.pointSize: Tk.label.medium
          }
        }
      }

      MFlickable {
        id: view
        anchors.fill: parent
        flickableDirection: Flickable.VerticalFlick
        contentWidth: width
        contentHeight: Math.max(0, listCol.height - Tk.spacing.small)
        ScrollBar.vertical: MScrollBar { flickable: view }

        // Each slot carries the list spacing under it, so a closing group's
        // gap shrinks with it.
        Column {
          id: listCol
          width: view.width

          Repeater {
            model: apps

            // Caelestia NotifDockList's delegate.
            delegate: MouseArea {
              id: slot
              required property string app
              required property bool closing
              property var group: null
              property bool adding: dock.populated
              property int startY

              function refresh() {
                const g = NotifService.groups.find(g => g.app === slot.app)
                if (g) group = g
              }
              function closeAll() { NotifService.dismissGroup(slot.app) }
              // x on a group's header: dismiss the whole group.
              function navDelete() { closeAll() }

              Connections { target: NotifService; function onGroupsChanged() { slot.refresh() } }
              // Rows made by the first sync start settled; later ones grow
              // in. Assigning breaks the binding either way.
              Component.onCompleted: {
                refresh()
                if (adding) Qt.callLater(() => slot.adding = false)
                else adding = false
              }

              width: listCol.width
              height: closing || adding ? 0 : inner.nonAnimHeight + Tk.spacing.small
              Behavior on height { Anim {} }

              opacity: closing || adding ? 0 : 1
              Behavior on opacity { Anim { type: "effects" } }
              Behavior on x { Anim {} }

              hoverEnabled: true
              cursorShape: pressed ? Qt.ClosedHandCursor : undefined
              acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
              preventStealing: true
              enabled: !closing
              drag.target: this
              drag.axis: Drag.XAxis

              onPressed: e => {
                startY = e.y
                if (e.button === Qt.RightButton) inner.toggleExpand(!inner.expanded)
                else if (e.button === Qt.MiddleButton) closeAll()
              }
              onPositionChanged: e => {
                if (pressed && Math.abs(e.y - startY) > 20) inner.toggleExpand(e.y - startY > 0)
              }
              onReleased: {
                if (Math.abs(x) < width * 0.3) x = 0
                else closeAll()
              }

              // Drop the row once its close animation has played.
              Timer {
                running: slot.closing
                interval: Tk.durations.normal
                onTriggered: dock.remove(slot.app)
              }

              NotifGroup {
                id: inner
                width: parent.width
                groupData: slot.group
                scale: slot.closing ? 0.6 : slot.adding ? 0 : 1
                Behavior on scale { Anim {} }
              }
            }
          }
        }
      }
    }

    // Caelestia clears one app at a time, faster the more there are.
    Timer {
      id: clearTimer
      property string last: ""
      repeat: true
      triggeredOnStart: true
      interval: Math.max(15, Math.min(80, 69.8 - 12.3 * Math.log(Math.max(1, NotifService.count))))
      onTriggered: {
        const g = NotifService.groups[0]
        if (!g || g.app === last) {
          stop()
          last = ""
          NotifService.clearAll()
          return
        }
        last = g.app
        NotifService.dismissGroup(g.app)
      }
    }

    // Clear-all moved inline to the header above; remove bottom floating FAB.
    Item { visible: false }
  }
}
