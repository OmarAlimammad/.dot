// Tip.qml — what's inside a tooltip card (the card itself: TipLayer.qml):
//
//   󰕾  Speakers                  icon (in the module's hue) + title
//   ▬▬▬▬▬▬▬▬▬▬▬───────           meter (optional, 0 … 1)
//   Output    Built-in Audio     rows: label / value
//
// or plain lines. Anything put inside it goes under them.
// Long text is cut off with an ellipsis, so the card never gets silly.

import QtQuick

Column {
  id: tip

  property string icon: ""
  property string title: ""
  property color hue: Theme.textMid
  property var lines: []
  property real meter: -1
  property var rows: []          // [[label, value, colour of the value?], …]
  default property alias content: extra.data

  readonly property int maxText: 320

  spacing: Theme.sp.sm

  Row {
    visible: tip.title !== ""
    spacing: Theme.sp.sm
    Icon {
      visible: tip.icon !== ""
      anchors.verticalCenter: parent.verticalCenter
      glyph: tip.icon
      color: tip.hue
    }
    Label {
      anchors.verticalCenter: parent.verticalCenter
      width: Math.min(implicitWidth, tip.maxText)
      text: tip.title
      color: Theme.textHi
      font.pixelSize: Theme.fontSize
      font.bold: true
    }
  }

  Column {
    visible: tip.lines.length > 0
    spacing: Theme.sp.xs
    Repeater {
      model: tip.lines
      Label {
        required property string modelData
        width: Math.min(implicitWidth, tip.maxText)
        text: modelData
        color: Theme.textMid
      }
    }
  }

  Meter {
    visible: tip.meter >= 0
    width: Math.max(implicitWidth, grid.visible ? grid.implicitWidth : 0)
    value: tip.meter
    fill: tip.hue
  }

  Grid {
    id: grid
    visible: tip.rows.length > 0
    columns: 2
    columnSpacing: Theme.sp.lg
    rowSpacing: Theme.sp.xs
    Repeater {
      model: tip.rows.length * 2
      Label {
        required property int index
        readonly property bool isLabel: index % 2 === 0
        width: Math.min(implicitWidth, isLabel ? 120 : 220)
        text: tip.rows[Math.floor(index / 2)]?.[index % 2] ?? ""
        color: isLabel ? Theme.textLow : tip.rows[Math.floor(index / 2)]?.[2] ?? Theme.textBody
        font.bold: !isLabel
      }
    }
  }

  Item {
    id: extra
    visible: children.length > 0
    implicitWidth: childrenRect.width
    implicitHeight: childrenRect.height
  }
}
