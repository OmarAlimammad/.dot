// AppRow.qml — an app in the system panel: its icon and name, how much of the
// processor and the memory it takes (the sorted one in its colour, and as a
// bar behind the row). On hover × closes it: asks first, and offers to force
// it when it doesn't go by itself.

import QtQuick
import Quickshell
import Quickshell.Widgets

Item {
  id: root

  required property var app              // see Sys.byId
  property string sort: "cpu"
  property real share: 0                 // of the biggest one in the list
  property bool focused: false
  property bool asking: false
  readonly property bool closing: Sys.closing[app.id] !== undefined
  readonly property bool stubborn: Sys.stubborn(app.id)
  readonly property bool hovered: hover.hovered
  readonly property bool acts: app.can && !closing && !asking && (hovered || focused)

  signal ask()
  signal close()
  signal force()

  readonly property var entry: Sys.entry(app.name)
  readonly property string picture: entry ? Quickshell.iconPath(entry.icon, true) : ""

  implicitHeight: Theme.ctl.md

  HoverHandler { id: hover }

  Rectangle {
    anchors.fill: parent
    color: root.hovered || root.focused || root.asking ? Theme.control : Theme.alpha(Theme.control, 0)
    Behavior on color { CAnim {} }
  }
  Rectangle {
    width: parent.width
    height: parent.height
    color: Theme.alpha(root.sort === "cpu" ? Theme.hue.cpu : Theme.hue.memory, 0.22)
    transform: Scale {
      xScale: root.share
      Behavior on xScale { Anim { kind: "enter" } }
    }
  }

  Item {
    id: icon
    x: Theme.sp.md
    anchors.verticalCenter: parent.verticalCenter
    width: Theme.iconSm
    height: Theme.iconSm
    IconImage {
      anchors.fill: parent
      visible: root.picture !== ""
      source: root.picture
    }
    Icon {
      anchors.fill: parent
      visible: root.picture === ""
      glyph: "\u{f0614}"
      color: Theme.textLow
    }
  }
  Label {
    anchors { left: icon.right; leftMargin: Theme.sp.md; right: side.left; rightMargin: Theme.sp.sm; verticalCenter: parent.verticalCenter }
    text: root.entry?.name || root.app.name
    color: root.closing ? Theme.textLow : Theme.textBody
  }

  Row {
    id: side
    anchors { right: parent.right; rightMargin: Theme.sp.md; verticalCenter: parent.verticalCenter }
    spacing: Theme.sp.sm

    Button {
      visible: root.acts
      anchors.verticalCenter: parent.verticalCenter
      size: Theme.ctl.sm
      raised: true
      ghost: true
      danger: true
      icon: "\u{f0156}"
      iconSize: Theme.fontSize
      onClicked: root.ask()
    }
    Button {
      visible: root.asking || root.stubborn
      anchors.verticalCenter: parent.verticalCenter
      size: Theme.ctl.sm
      padding: Theme.sp.sm
      textSize: Theme.textXs
      text: root.stubborn ? "force it" : "close it?"
      on: true
      hue: Theme.red
      onClicked: root.stubborn ? root.force() : root.close()
    }
    Label {
      visible: root.closing && !root.stubborn
      anchors.verticalCenter: parent.verticalCenter
      text: "closing…"
      color: Theme.textLow
      font.pixelSize: Theme.textXs
    }
    Label {
      visible: !root.asking && !root.closing
      anchors.verticalCenter: parent.verticalCenter
      width: 40
      horizontalAlignment: Text.AlignRight
      text: root.app.cpu.toFixed(root.app.cpu < 10 ? 1 : 0) + "%"
      color: root.sort === "cpu" ? Theme.bright(Theme.hue.cpu) : Theme.textLow
      font.pixelSize: Theme.textSm
      font.bold: root.sort === "cpu"
    }
    Label {
      visible: !root.asking && !root.closing
      anchors.verticalCenter: parent.verticalCenter
      width: 52
      horizontalAlignment: Text.AlignRight
      text: Sys.size(root.app.mem)
      color: root.sort === "mem" ? Theme.bright(Theme.hue.memory) : Theme.textLow
      font.pixelSize: Theme.textSm
      font.bold: root.sort === "mem"
    }
  }

  FocusRing { shown: root.focused }
}
