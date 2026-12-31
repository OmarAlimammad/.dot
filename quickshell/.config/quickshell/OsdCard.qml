// OsdCard.qml — what the on-screen display shows (Osd.qml's text and value),
// on the desktop and on the lock screen:
//
//   󰕾  ▬▬▬▬▬▬▬▬▬───────  45%      with a value: the icon says of what
//   caffeine on                   without

import QtQuick

Card {
  id: root

  readonly property bool level: Osd.value >= 0

  implicitWidth: level ? 280 : Math.max(120, line.implicitWidth + 2 * Theme.sp.lg)
  implicitHeight: Theme.ctl.lg + Theme.sp.xs

  // measured apart: an elided label's own width would depend on itself
  TextMetrics {
    id: words
    text: Osd.words
    font.family: Theme.font
    font.pixelSize: Theme.textMd
    font.bold: true
  }

  Row {
    id: line
    anchors.centerIn: parent
    spacing: Theme.sp.md

    Icon {
      visible: root.level && Osd.glyph !== ""
      anchors.verticalCenter: parent.verticalCenter
      glyph: Osd.glyph
      size: Theme.iconLg
      color: Theme.bright(Osd.hue)
    }
    Meter {
      visible: root.level
      anchors.verticalCenter: parent.verticalCenter
      width: 160
      height: Theme.sp.xs + Theme.sp.xxs
      value: Osd.value / 100
      fill: Osd.hue
    }
    Label {
      anchors.verticalCenter: parent.verticalCenter
      width: root.level ? 44 : Math.min(Math.ceil(words.advanceWidth) + 1, 400)
      horizontalAlignment: root.level ? Text.AlignRight : Text.AlignLeft
      text: Osd.words
      color: Theme.textHi
      font.bold: true
    }
  }
}
