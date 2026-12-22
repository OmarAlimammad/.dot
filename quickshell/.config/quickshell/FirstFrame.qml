// FirstFrame.qml — put inside a window that is loaded when it opens: tells its
// Reveal (`waits: true`) when the first frame is on the screen, so the
// entrance starts then. Listens to nothing after that.

import QtQuick

Item {
  id: root

  required property Reveal reveal

  Connections {
    target: root.reveal.waiting ? root.Window.window : null
    function onFrameSwapped() { root.reveal.arrived() }
  }
}
