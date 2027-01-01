// LockShade.qml — a shade in a lower corner of the lock screen (LockSurface.qml),
// so the words read on a bright painting too.

import QtQuick
import QtQuick.Shapes

Shape {
  id: root

  property bool mirrored: false        // the right corner
  property real strength: 0.6

  anchors.bottom: parent.bottom
  anchors.left: mirrored ? undefined : parent.left
  anchors.right: mirrored ? parent.right : undefined

  ShapePath {
    strokeWidth: -1
    fillGradient: RadialGradient {
      centerX: root.mirrored ? root.width : 0
      centerY: root.height
      focalX: centerX
      focalY: centerY
      centerRadius: root.width
      GradientStop { position: 0; color: Theme.alpha(Theme.bg0h, root.strength) }
      GradientStop { position: 0.35; color: Theme.alpha(Theme.bg0h, root.strength * 0.85) }
      GradientStop { position: 1; color: Theme.alpha(Theme.bg0h, 0) }
    }
    startX: 0; startY: 0
    PathLine { x: root.width; y: 0 }
    PathLine { x: root.width; y: root.height }
    PathLine { x: 0; y: root.height }
    PathLine { x: 0; y: 0 }
  }
}
