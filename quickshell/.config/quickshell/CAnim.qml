// CAnim.qml — a ColorAnimation with the theme's hover timing.

import QtQuick

ColorAnimation {
  duration: Theme.dur.hover
  easing.type: Easing.BezierSpline
  easing.bezierCurve: Theme.ease.standard
}
