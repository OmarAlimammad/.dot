// OsdCard.qml — what the on-screen display shows (Osd.qml's text and value);
// the lock screen says it in its own corner (LockSurface.qml):
//
//   volume  ▬▬▬▬▬▬▬▬▬───────  45      with a value
//   caffeine on                       without

import QtQuick

Card {
  id: root

  implicitWidth: Math.max(120, line.implicitWidth + 2 * Theme.sp.lg)
  implicitHeight: Theme.ctl.lg + Theme.sp.xs

  // measured apart: an elided label's own width would depend on itself
  TextMetrics {
    id: words
    text: Osd.level ? Osd.what : Osd.text
    font: text_.font
  }

  Row {
    id: line
    anchors.centerIn: parent
    spacing: Theme.sp.lg

    Label {
      id: text_
      anchors.verticalCenter: parent.verticalCenter
      width: Math.min(Math.ceil(words.advanceWidth) + 1, Osd.level ? 200 : 400)
      text: words.text
      color: Osd.level ? Theme.textBody : Theme.textHi
      font.bold: !Osd.level
    }
    Meter {
      visible: Osd.level
      anchors.verticalCenter: parent.verticalCenter
      width: 160
      height: Theme.sp.xs + Theme.sp.xxs
      value: Osd.value / 100
      fill: Theme.bright(Osd.hue)
    }
    Label {
      visible: Osd.level
      anchors.verticalCenter: parent.verticalCenter
      width: 40                         // "muted", so the card keeps its size
      horizontalAlignment: Text.AlignRight
      text: Osd.amount
      color: Theme.textHi
      font.bold: true
    }
  }
}
