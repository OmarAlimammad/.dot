// NotifCard.qml — one notification, as a popup or in the history panel:
//
//   ▌ Brave · 2m                          ×   app, when; × on hover
//   ▌ [img]  Summary in bold
//   ▌        Body text, links work
//   ▌        ▬▬▬▬▬▬▬▬▬▬──────                  progress (the "value" hint)
//   ▌        [ Open ]  [ Mark read ]           actions (no inline reply)
//   ▔▔▔▔▔▔▔▔▔▔▔▔▔▔▔▔▔                          popup: time left, pauses on hover
//
// The edge on the left is the urgency: dim (low), aqua (normal), red
// (critical). Click = the app's default action (usually "show me"), or hide
// the popup. Right-click or × = dismiss for good.

import QtQuick
import Quickshell
import Quickshell.Services.Notifications

Rectangle {
  id: card

  required property QtObject notif      // a Notification, or a SavedNotif.qml
  property bool popup: true
  readonly property bool low: notif?.urgency === NotificationUrgency.Low
  readonly property bool critical: notif?.urgency === NotificationUrgency.Critical
  readonly property color accent: critical ? Theme.crit : low ? Theme.bg3 : Theme.hue.notifs
  readonly property var defaultAction: notif?.actions.find(a => a.identifier === "default") ?? null
  readonly property var buttons: notif?.actions.filter(a => a.identifier !== "default" && a.text !== "") ?? []

  signal hide()

  // A dismissed notification is destroyed at once; hold on to it until the
  // card is gone, or its text would go blank on the way out.
  RetainableLock { object: card.notif?.saved ? null : card.notif; locked: true }

  // The picture on the left: the notification's own image, else the app's
  // icon; names that aren't in the icon theme are left out (no placeholder).
  // Never from the web: an app could tell from that when you see it.
  function resolve(v) {
    if (!v) return ""
    if (v.startsWith("image://icon/")) return Quickshell.iconPath(v.substr(13), true)
    if (v.startsWith("/")) return "file://" + v
    if (/^(file|image):\/\//i.test(v)) return v
    return Quickshell.iconPath(v, true)
  }
  readonly property string picture: resolve(notif?.image) || resolve(notif?.appIcon)
                                    || resolve(notif?.desktopEntry)

  width: Theme.notifWidth
  implicitHeight: content.implicitHeight + 2 * Theme.sp.md
  radius: Theme.radius
  // a popup is a floating card of its own; in the panel it sits on one
  color: popup ? Theme.card
       : press.pressed ? Theme.controlPressed : hover.hovered ? Theme.controlHover : Theme.control
  border.width: popup ? Theme.line : 0
  border.color: hover.hovered ? Theme.controlHover : Theme.cardEdge
  Behavior on border.color { CAnim {} }
  Behavior on color { enabled: !card.popup; CAnim {} }

  HoverHandler { id: hover }

  // urgency
  Rectangle {
    width: Theme.stripe
    height: parent.height
    color: card.accent
  }

  MouseArea {
    id: press
    anchors.fill: parent
    acceptedButtons: Qt.LeftButton | Qt.RightButton
    cursorShape: card.defaultAction ? Qt.PointingHandCursor : Qt.ArrowCursor
    onClicked: e => {
      if (e.button === Qt.RightButton) { card.notif?.dismiss(); return }
      if (card.defaultAction) {
        card.defaultAction.invoke()       // (dismisses it too, unless it's to stay)
      } else if (card.popup) card.hide()
    }
  }

  Column {
    id: content
    x: Theme.stripe + Theme.sp.md
    y: Theme.sp.md
    width: card.width - x - Theme.sp.md
    spacing: Theme.sp.sm

    // app · when                                  ×
    Item {
      width: parent.width
      height: Theme.sp.lg

      Label {
        anchors.verticalCenter: parent.verticalCenter
        width: Math.min(implicitWidth, parent.width - close.width - Theme.sp.sm)
        text: (card.notif?.appName || "notification") + "  ·  " + Notifs.ago(card.notif, clock.date.getTime())
        color: Theme.textLow
        font.pixelSize: Theme.textSm
      }

      Button {
        id: close
        anchors.right: parent.right
        anchors.rightMargin: -Theme.sp.xs
        anchors.verticalCenter: parent.verticalCenter
        size: Theme.ctl.sm
        ghost: true
        raised: !card.popup
        danger: true
        icon: "\u{f0156}"
        opacity: hover.hovered ? 1 : 0
        onClicked: card.notif?.dismiss()
      }
    }

    Row {
      width: parent.width
      spacing: Theme.sp.md

      Image {
        id: image
        visible: source != "" && status === Image.Ready
        source: card.picture
        width: Theme.ctl.lg
        height: Theme.ctl.lg
        sourceSize: Qt.size(2 * width, 2 * height)
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
      }

      Column {
        width: parent.width - (image.visible ? image.width + parent.spacing : 0)
        spacing: Theme.sp.xs

        Label {
          width: parent.width
          text: card.notif?.summary ?? ""
          color: card.low ? Theme.textMid : Theme.textHi
          font.pixelSize: Theme.fontSize
          font.bold: true
          wrapMode: Text.Wrap
          maximumLineCount: 2
        }

        Label {
          visible: text !== ""
          width: parent.width
          // no pictures: Qt would fetch them from the web
          text: (card.notif?.body ?? "").replace(/<(?=\s*img\b)/gi, "&lt;").replace(/\n/g, "<br>")
          textFormat: Text.StyledText
          color: card.low ? Theme.textMid : Theme.textBody
          linkColor: Theme.bright(Theme.blue)
          wrapMode: Text.Wrap
          maximumLineCount: card.popup ? 4 : 12
          lineHeight: 1.1
          onLinkActivated: link => Qt.openUrlExternally(link)
        }

        Meter {
          visible: card.notif?.hints?.value !== undefined
          width: parent.width
          value: (card.notif?.hints?.value ?? 0) / 100
          fill: card.accent
        }
      }
    }

    // action buttons
    Flow {
      visible: card.buttons.length > 0
      width: parent.width
      spacing: Theme.sp.sm
      Repeater {
        model: card.buttons
        Button {
          required property var modelData
          size: Theme.ctl.sm
          raised: !card.popup
          text: modelData.text
          onClicked: modelData.invoke()   // (as above)
        }
      }
    }
  }

  // Popup: a line along the bottom that runs out with the timeout. Hovering
  // the card pauses it.
  Rectangle {
    id: timeLeft
    readonly property int total: card.popup && card.notif ? Notifs.timeout(card.notif) : 0
    property real progress: 1
    visible: total > 0
    anchors.bottom: parent.bottom
    anchors.bottomMargin: Theme.line
    x: Theme.stripe
    height: Theme.line
    width: card.width - x - Theme.line
    color: Theme.alpha(card.accent, 0.6)
    transform: Scale { xScale: timeLeft.progress }

    // (time, not motion: it runs with reduced motion too)
    NumberAnimation on progress {
      id: countdown
      running: timeLeft.total > 0
      paused: running && hover.hovered
      from: 1
      to: 0
      duration: timeLeft.total
      onFinished: card.hide()
    }
  }

  // A replacement (same id, new text) starts the countdown over.
  Connections {
    target: card.notif
    function onSummaryChanged() { if (countdown.running || timeLeft.total > 0) countdown.restart() }
    function onBodyChanged() { if (countdown.running || timeLeft.total > 0) countdown.restart() }
  }

  SystemClock {
    id: clock
    precision: SystemClock.Minutes
  }
}
