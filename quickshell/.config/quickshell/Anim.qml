// Anim.qml — a NumberAnimation with the theme's timing. `kind` picks the
// duration and the curve (Theme.dur / Theme.ease):
//   hover, state, list   standard curve
//   enter                decelerating
//   exit                 accelerating, shorter
//   pop                  state duration, a small overshoot (small things only)

import QtQuick

NumberAnimation {
  property string kind: "state"

  duration: kind === "pop" ? Theme.dur.state : (Theme.dur[kind] ?? Theme.dur.state)
  easing.type: kind === "pop" ? Easing.OutBack : Easing.BezierSpline
  easing.overshoot: Theme.ease.overshoot
  easing.bezierCurve: kind === "enter" ? Theme.ease.decel
                    : kind === "exit" ? Theme.ease.accel
                    : Theme.ease.standard
}
