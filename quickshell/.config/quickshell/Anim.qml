// Anim.qml — a NumberAnimation with the theme's timing. `kind` picks the
// duration and the curve (Theme.dur / Theme.ease):
//   hover, state, list   standard curve
//   enter                decelerating
//   exit                 accelerating, shorter
//   pop                  state duration, a slight overshoot (small things only)
//   trail                enter duration, slow to leave (the workspace line)

import QtQuick

NumberAnimation {
  property string kind: "state"

  duration: kind === "pop" ? Theme.dur.state
          : kind === "trail" ? Theme.dur.enter
          : (Theme.dur[kind] ?? Theme.dur.state)
  // (a bezierCurve always sets the type to BezierSpline: no OutBack here)
  easing.type: Easing.BezierSpline
  easing.bezierCurve: kind === "enter" ? Theme.ease.decel
                    : kind === "exit" ? Theme.ease.accel
                    : kind === "pop" ? Theme.ease.pop
                    : kind === "trail" ? Theme.ease.trail
                    : Theme.ease.standard
}
