// MenuPreview.qml — the right half of the clipboard and templates menus: the
// selected one in full (Menus.preview): its text (a template's in colour), its
// picture, or a colour.
// Below it what it is, and the second thing to do with it (Ctrl + T / Del;
// a click works too). The wheel scrolls a long text.

import QtQuick

Rectangle {
  id: root

  property var item: null               // the selected row
  readonly property var shown: Menus.preview
  signal acted()

  color: Theme.well

  readonly property bool code: !!shown.code

  Flickable {
    id: flick
    anchors { fill: parent; margins: Theme.sp.lg; bottomMargin: foot.height + Theme.sp.md }
    visible: (root.code || root.shown.text !== "") && root.shown.swatch === ""
    clip: true
    contentWidth: width
    contentHeight: root.code ? code.implicitHeight : words.implicitHeight
    boundsBehavior: Flickable.StopAtBounds
    // Two of them: only our own markup may ever be read as markup, never what
    // was copied (an <img> in it would be fetched).
    Label {
      id: code
      visible: root.code
      width: flick.width
      text: root.shown.code ?? ""
      textFormat: Text.StyledText
      lineHeight: 1.3
      wrapMode: Text.WrapAtWordBoundaryOrAnywhere
      elide: Text.ElideNone
      onTextChanged: flick.contentY = 0
    }
    Label {
      id: words
      visible: !root.code
      width: flick.width
      text: root.shown.text
      font.pixelSize: Theme.textMd
      lineHeight: 1.3
      wrapMode: Text.WrapAtWordBoundaryOrAnywhere
      elide: Text.ElideNone
      onTextChanged: flick.contentY = 0
    }
  }

  Image {
    anchors.fill: flick
    visible: root.shown.picture !== ""
    source: root.shown.picture
    // never blown up past its own size, but for the thumbnail it starts as
    fillMode: sourceSize.width > width || sourceSize.height > height || !root.shown.picture.includes("/big-")
              ? Image.PreserveAspectFit : Image.Pad
    asynchronous: true
    retainWhileLoading: true
  }

  Rectangle {
    visible: root.shown.swatch !== ""
    anchors.fill: flick
    color: root.shown.swatch || "transparent"
    radius: Theme.radius
  }

  Item {
    id: foot
    anchors { left: parent.left; right: parent.right; bottom: parent.bottom; leftMargin: Theme.sp.lg; rightMargin: Theme.sp.lg }
    height: Theme.ctl.lg

    Row {
      anchors.verticalCenter: parent.verticalCenter
      spacing: Theme.sp.sm
      Label { text: root.shown.kind; color: Menus.hue; font.pixelSize: Theme.textSm; font.bold: true }
      Label { text: root.shown.detail; color: Theme.textLow; font.pixelSize: Theme.textSm }
    }

    Row {
      id: action
      readonly property var act: root.item?.action
      readonly property color tint: act?.danger ? Theme.crit : Menus.hue
      visible: !!act
      anchors { right: parent.right; verticalCenter: parent.verticalCenter }
      spacing: Theme.sp.xs
      Label {
        rightPadding: Theme.sp.xs
        anchors.verticalCenter: parent.verticalCenter
        text: action.act?.label ?? ""
        color: over.containsMouse ? action.tint : Theme.textMid
        font.pixelSize: Theme.textSm
        Behavior on color { CAnim {} }
      }
      Repeater {
        model: action.act?.keys ?? []
        Chip {
          required property string modelData
          text: modelData
          color: Theme.control
          textColor: over.containsMouse ? action.tint : Theme.textBody
        }
      }
    }
    MouseArea {
      id: over
      visible: action.visible
      x: action.x - Theme.sp.sm
      width: action.width + 2 * Theme.sp.sm
      height: parent.height
      hoverEnabled: true
      cursorShape: Qt.PointingHandCursor
      onClicked: root.acted()
    }
  }
}
