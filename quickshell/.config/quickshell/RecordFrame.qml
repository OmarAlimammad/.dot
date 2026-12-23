// RecordFrame.qml — the red frame around the part of the screen being recorded
// (Record.qml), gray while paused. It sits just outside of it, so it isn't in
// the video. Clicks go through.
// Not a "quickshell-…" namespace: those get blurred, and there is nothing here
// to blur, only a large empty window (layerrules.lua).

import QtQuick
import Quickshell
import Quickshell.Wayland

PanelWindow {
  id: win

  readonly property int out: Theme.line + 1      // a pixel of air, for rounding
  property var info: null
  Component.onCompleted: info = Record.info       // kept while it goes away

  screen: Quickshell.screens.find(s => s.name === Record.info?.monitor) ?? Quickshell.screens[0]
  anchors { top: true; left: true }
  margins.left: (info?.x ?? 0) - out
  margins.top: (info?.y ?? 0) - out
  implicitWidth: (info?.w ?? 0) + 2 * out
  implicitHeight: (info?.h ?? 0) + 2 * out
  exclusionMode: ExclusionMode.Ignore
  WlrLayershell.layer: WlrLayer.Overlay
  WlrLayershell.namespace: "qs-record-frame"
  WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
  mask: Region {}
  color: "transparent"

  Rectangle {
    anchors.fill: parent
    color: "transparent"
    border.width: Theme.line
    border.color: Record.paused ? Theme.textLow : Theme.bright(Theme.hue.record)
  }
}
