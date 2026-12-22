// Reveal.qml — the open / closed state of anything that animates in and out
// (panels, menus, tooltips, the OSD):
//
//   open       what's wanted
//   progress   0 (gone) … 1 (fully in), animated: enter decelerates, exit
//              accelerates and is shorter
//   alive      keep it loaded: open, or still on its way out
//
// Turning it around halfway goes back from where it is, in the time that
// distance takes, so toggling fast never jumps or restarts.
//
// A window that is loaded when it opens needs a moment before it can be seen,
// and would miss the start of its own entrance. With `waits`, the entrance
// starts once the window's first frame is out (FirstFrame.qml inside it).
//
//   Reveal { id: r; open: Settings.open }
//   LazyLoader { active: r.alive; … }      unloads only after the exit

import QtQuick

QtObject {
  id: root

  property bool open: false
  property bool waits: false
  property int enterDuration: Theme.dur.enter
  property int exitDuration: Theme.dur.exit

  property real progress: 0
  readonly property bool alive: open || progress > 0
  readonly property bool moving: anim.running

  property bool waiting: false
  function arrived() { if (waiting) go() }

  function go() {
    anim.stop()
    if (waits && open && progress === 0 && !waiting) { waiting = true; return }
    waiting = false
    const to = open ? 1 : 0
    anim.from = progress
    anim.to = to
    anim.duration = Math.round((open ? enterDuration : exitDuration) * Math.abs(to - progress))
    anim.easing.bezierCurve = open ? Theme.ease.decel : Theme.ease.accel
    anim.start()
  }

  onOpenChanged: go()
  Component.onCompleted: if (open) go()

  property NumberAnimation anim: NumberAnimation {
    target: root
    property: "progress"
    easing.type: Easing.BezierSpline
  }
}
