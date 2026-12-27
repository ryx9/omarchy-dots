import QtQuick
import Quickshell
import qs.Commons
import qs.Ui

// Compact bar-style switcher widget for the built-in Omarchy bar so users can
// always jump directly to Glass 3D or Minimap from Default mode.
Panel {
  id: root
  moduleName: "rixx.bar-switcher"
  ipcTarget: "rixx.bar-switcher"
  manageIpc: false

  property int cursorIndex: 0
  property bool cursorActive: false
  property bool cursorFromPointer: false

  readonly property var options: [
    { id: "omarchy-default", label: "Default", desc: "Built-in Omarchy bar", isDefault: true },
    { id: "ml4w-glass-center", label: "Glass 3D", desc: "Smoked 3D glass islands", isDefault: false },
    { id: "masroof-minimap", label: "Minimap", desc: "Flat matte bar & workspace minimap", isDefault: false }
  ]

  function switchBar(opt) {
    root.close()
    if (!opt) return
    const theme = opt.isDefault ? "omarchy-default" : opt.id
    const py = "import json, os; p=os.path.expanduser('~/.config/omacale/settings.json'); "
      + "d=json.load(open(p)) if os.path.exists(p) else {}; "
      + "b=d.setdefault('bar',{}); m=b.setdefault('ml4w',{}); m['enabled']=True; m['theme']=" + JSON.stringify(theme) + "; "
      + "os.makedirs(os.path.dirname(p), exist_ok=True); json.dump(d, open(p,'w'), indent=4)"
    // Switch instantaneously via IPC when omacale.bar is loaded (keeps all
    // desktop widgets alive); fall back to activating omacale.bar if standalone.
    Quickshell.execDetached([
      "sh", "-c",
      "omarchy-shell omacale ml4wTheme " + shellQuote(theme)
        + " >/dev/null 2>&1 || (python3 -c " + shellQuote(py) + " && omarchy bar use omacale.bar)"
    ])
  }

  function shellQuote(s) {
    return "'" + String(s).replace(/'/g, "'\\''") + "'"
  }

  function moveCursor(dy) {
    cursorActive = true
    cursorFromPointer = false
    cursorIndex = (cursorIndex + dy + options.length) % options.length
  }

  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  WidgetButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    text: "󰒓"
    fontSize: Style.font.body + 1
    horizontalMargin: 7
    onPressed: function() { root.toggle() }
  }

  KeyboardPanel {
    id: panel
    anchorItem: button
    owner: root
    bar: root.bar
    open: root.opened
    focusTarget: keyCatcher
    contentWidth: panel.fittedContentWidth(Style.space(260))
    contentHeight: panel.fittedContentHeight(column.implicitHeight, Style.space(320))

    PanelKeyCatcher {
      id: keyCatcher
      anchors.fill: parent
      onCloseRequested: root.close()
      onTabRequested: function(direction) { root.switchPanel(direction) }
      onMoveRequested: function(dx, dy) { if (dy !== 0) root.moveCursor(dy) }
      onActivateRequested: {
        if (root.cursorIndex >= 0 && root.cursorIndex < root.options.length)
          root.switchBar(root.options[root.cursorIndex])
      }

      Column {
        id: column
        width: parent.width
        spacing: Style.space(8)

        PanelSectionHeader {
          text: "BAR STYLE"
          foreground: root.foreground
          fontFamily: root.fontFamily
        }

        Column {
          width: column.width
          spacing: Style.space(2)

          Repeater {
            model: root.options
            delegate: CursorSurface {
              id: row
              required property int index
              required property var modelData

              width: column.width
              height: Style.space(42)
              foreground: root.foreground
              hasCursor: root.cursorActive && root.cursorIndex === row.index
              current: modelData.isDefault

              MouseArea {
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.switchBar(row.modelData)
                onContainsMouseChanged: {
                  if (containsMouse) {
                    root.cursorActive = true
                    root.cursorIndex = row.index
                    root.cursorFromPointer = true
                  } else if (root.cursorFromPointer && root.cursorIndex === row.index) {
                    root.cursorActive = false
                    root.cursorIndex = -1
                    root.cursorFromPointer = false
                  }
                }
              }

              Column {
                anchors.left: parent.left
                anchors.leftMargin: Style.space(10)
                anchors.right: parent.right
                anchors.rightMargin: Style.space(10)
                anchors.verticalCenter: parent.verticalCenter
                spacing: 1

                Text {
                  text: row.modelData.label + (row.modelData.isDefault ? "  •" : "")
                  color: root.foreground
                  font.family: root.fontFamily
                  font.pixelSize: Style.font.body
                  font.bold: row.modelData.isDefault
                }
                Text {
                  text: row.modelData.desc
                  color: Qt.alpha(root.foreground, 0.6)
                  font.family: root.fontFamily
                  font.pixelSize: Style.font.caption
                  elide: Text.ElideRight
                  width: parent.width
                }
              }
            }
          }
        }
      }
    }
  }
}
