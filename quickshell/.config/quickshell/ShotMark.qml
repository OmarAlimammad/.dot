// ShotMark.qml — one thing drawn on a screenshot (ShotEditor.qml). It sits in
// a parent measured in the picture's own pixels; `mark` says what it is:
//
//   { type, color, size (0-2), x0, y0, x1, y1 }     arrow, box, blur
//   { type, color, size, points: [{x, y}, …] }      pen, marker
//   { type, color, size, x0, y0, text }             text
//   { type, color, size, x0, y0, n }                step (a numbered dot)
//
// `box` is where it is, for picking it up with the move tool.

import QtQuick
import QtQuick.Shapes

Item {
  id: root

  property var mark: null
  property string source: ""            // the picture: blur reads it
  property int fullW: 0                 // … and its size
  property int fullH: 0
  property real unit: 1                 // the monitor's scale: same look on any screen

  readonly property string type: mark?.type ?? ""
  readonly property int size: mark?.size ?? 1
  readonly property color ink: mark?.color ?? "transparent"
  // what goes with the ink: behind text, and the digit on a step
  readonly property color paper: Qt.colorEqual(ink, Theme.bg0h) ? Theme.fg0 : Theme.bg0h
  readonly property real stroke: (type === "marker" ? [14, 22, 34] : [3, 5, 8])[size] * unit
  readonly property rect box: Qt.rect(x + item.x, y + item.y, item.width, item.height)
  readonly property Item item: loader.item ?? loader

  // the rectangle between the two corners, whichever way it was dragged
  readonly property rect span: mark && mark.x1 !== undefined
    ? Qt.rect(Math.min(mark.x0, mark.x1), Math.min(mark.y0, mark.y1),
              Math.abs(mark.x1 - mark.x0), Math.abs(mark.y1 - mark.y0))
    : Qt.rect(0, 0, 0, 0)

  Loader {
    id: loader
    sourceComponent: ({ arrow: arrow, box: frame, blur: blur, pen: line, marker: line,
                        text: words, step: step })[root.type] ?? null
  }

  Component {
    id: arrow
    Shape {
      id: shape
      readonly property var m: root.mark
      readonly property real len: Math.max(1, Math.hypot(m.x1 - m.x0, m.y1 - m.y0))
      readonly property real ux: (m.x1 - m.x0) / len
      readonly property real uy: (m.y1 - m.y0) / len
      readonly property real head: Math.min(len, root.stroke * 4.5)
      readonly property real wing: head * 0.5
      readonly property real pad: wing + root.stroke
      x: root.span.x - pad
      y: root.span.y - pad
      width: root.span.width + 2 * pad
      height: root.span.height + 2 * pad
      // the tip, and the middle of the head's back edge
      readonly property real tx: m.x1 - x
      readonly property real ty: m.y1 - y
      readonly property real bx: tx - ux * head
      readonly property real by: ty - uy * head
      preferredRendererType: Shape.CurveRenderer

      ShapePath {
        strokeColor: root.ink
        strokeWidth: root.stroke
        fillColor: "transparent"
        capStyle: ShapePath.FlatCap
        startX: shape.m.x0 - shape.x
        startY: shape.m.y0 - shape.y
        // a little into the head, so no seam shows
        PathLine { x: shape.bx + shape.ux; y: shape.by + shape.uy }
      }
      ShapePath {
        strokeColor: "transparent"
        strokeWidth: -1
        fillColor: root.ink
        startX: shape.tx
        startY: shape.ty
        PathLine { x: shape.bx - shape.uy * shape.wing; y: shape.by + shape.ux * shape.wing }
        PathLine { x: shape.bx + shape.uy * shape.wing; y: shape.by - shape.ux * shape.wing }
        PathLine { x: shape.tx; y: shape.ty }
      }
    }
  }

  Component {
    id: frame
    Rectangle {
      x: root.span.x
      y: root.span.y
      width: root.span.width
      height: root.span.height
      color: "transparent"
      border.width: Math.round(root.stroke)
      border.color: root.ink
    }
  }

  // Big flat pixels: the picture decoded very small (every block is the
  // average of what was there), then blown up again without smoothing. What
  // was under it is not in the saved file.
  Component {
    id: blur
    Item {
      x: Math.round(root.span.x)
      y: Math.round(root.span.y)
      width: Math.round(root.span.width)
      height: Math.round(root.span.height)
      clip: true
      Image {
        x: -parent.x
        y: -parent.y
        width: root.fullW
        height: root.fullH
        source: root.source
        sourceSize.width: Math.max(1, Math.ceil(root.fullW / ([10, 16, 26][root.size] * root.unit)))
        smooth: false
      }
    }
  }

  // pen and marker. The marker is see-through as a whole (a layer), so it
  // doesn't get darker where it crosses itself.
  Component {
    id: line
    Shape {
      id: stroke
      readonly property var pts: root.mark.points
      readonly property rect around: {
        let l = Infinity, t = Infinity, r = -Infinity, b = -Infinity
        for (const p of pts) {
          l = Math.min(l, p.x); r = Math.max(r, p.x)
          t = Math.min(t, p.y); b = Math.max(b, p.y)
        }
        const pad = Math.ceil(root.stroke / 2) + 1
        return Qt.rect(Math.floor(l) - pad, Math.floor(t) - pad,
                       Math.ceil(r - l) + 2 * pad + 1, Math.ceil(b - t) + 2 * pad + 1)
      }
      x: around.x
      y: around.y
      width: around.width
      height: around.height
      opacity: root.type === "marker" ? 0.45 : 1
      layer.enabled: root.type === "marker"
      preferredRendererType: Shape.CurveRenderer

      ShapePath {
        strokeColor: root.ink
        strokeWidth: root.stroke
        fillColor: "transparent"
        capStyle: root.type === "marker" ? ShapePath.FlatCap : ShapePath.RoundCap
        joinStyle: ShapePath.RoundJoin
        // through the middles of the points, so a fast hand has no corners
        PathSvg {
          path: {
            const p = stroke.pts.map(q => ({ x: q.x - stroke.x, y: q.y - stroke.y }))
            let d = `M ${p[0].x} ${p[0].y}`
            for (let i = 1; i < p.length - 1; i++)
              d += ` Q ${p[i].x} ${p[i].y} ${(p[i].x + p[i + 1].x) / 2} ${(p[i].y + p[i + 1].y) / 2}`
            const end = p[p.length - 1]
            return d + ` L ${end.x + (p.length === 1 ? 0.5 : 0)} ${end.y}`
          }
        }
      }
    }
  }

  Component {
    id: words
    Rectangle {
      x: root.mark.x0
      y: root.mark.y0
      width: label.implicitWidth + 2 * label.x
      height: label.implicitHeight + 2 * label.y
      color: Theme.alpha(root.paper, 0.9)
      Text {
        id: label
        x: Math.round(8 * root.unit)
        y: Math.round(4 * root.unit)
        text: root.mark.text
        textFormat: Text.PlainText
        color: root.ink
        font.family: Theme.font
        font.bold: true
        font.pixelSize: Math.round([18, 26, 40][root.size] * root.unit)
        renderType: Text.CurveRendering
      }
    }
  }

  Component {
    id: step
    Rectangle {
      width: Math.round([28, 38, 54][root.size] * root.unit)
      height: width
      x: Math.round(root.mark.x0 - width / 2)
      y: Math.round(root.mark.y0 - width / 2)
      radius: width / 2
      color: root.ink
      Text {
        anchors.centerIn: parent
        text: root.mark.n
        color: root.paper
        font.family: Theme.font
        font.bold: true
        font.pixelSize: Math.round(parent.width * 0.58)
        renderType: Text.CurveRendering
      }
    }
  }
}
