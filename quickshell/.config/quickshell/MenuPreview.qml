// MenuPreview.qml — the right half of the clipboard and templates menus: the
// selected one in full (Menus.preview): its text (a template's in colour), its
// picture, or a colour.
// The wheel scrolls a long text. What it is, and what can be done with it:
// the menu's bottom line (Menu.qml).

import QtQuick

Rectangle {
  id: root

  readonly property var shown: Menus.preview

  color: Theme.well

  readonly property bool code: !!shown.code

  Flickable {
    id: flick
    anchors { fill: parent; margins: Theme.sp.lg }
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
}
