// NotifCard.qml — one notification, as a popup or a row in the history panel:
//
//   [icon]  Summary in bold      Brave · 2m      app, when; × on hover
//           Body text, links work, two lines …   all of it on hover
//           ▬▬▬▬▬▬▬▬▬▬──────                     progress (the "value" hint)
//           Open   Mark read                     actions (no inline reply)
//
// Colour only when it matters: critical has a red edge and title, low is dimmed.
// A popup leaves after its time (Notifs.timeout); hovering pauses that. Click =
// the app's default action (usually "show me"), or hide the popup. Right-click
// or × = dismiss for good.

import QtQuick
import Quickshell
import Quickshell.Services.Notifications

Rectangle {
  id: card

  required property QtObject notif      // a Notification, or a SavedNotif.qml
  property bool popup: true
  property bool grouped: false          // under a heading that says the app already
  readonly property bool low: notif?.urgency === NotificationUrgency.Low
  readonly property bool critical: notif?.urgency === NotificationUrgency.Critical
  readonly property var defaultAction: notif?.actions.find(a => a.identifier === "default") ?? null
  readonly property var buttons: notif?.actions.filter(a => a.identifier !== "default" && a.text !== "") ?? []

  // All of the text, once the mouse has rested here. It stays open: closing
  // again would move the ones below from under the mouse.
  property bool expanded: false
  Timer {
    running: hover.hovered && !card.expanded
    interval: card.popup ? 120 : Theme.tipDelay
    onTriggered: card.expanded = true
  }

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

  readonly property int pad: popup ? Theme.sp.md : Theme.sp.sm
  readonly property int side: Theme.ctl.md        // the picture
  // only a title: it sits in the middle, next to the picture
  readonly property bool lone: !bodyBox.visible && !meter.visible && !actions.visible

  width: Theme.notifWidth
  implicitHeight: Math.max(side, content.implicitHeight) + 2 * pad
  radius: Theme.radius
  // a popup is a card like the menu; in the panel it's a row, lit under the mouse
  color: popup ? Theme.alpha(Theme.bg0, 0.97)
       : press.pressed ? Theme.controlHover : hover.hovered ? Theme.control : Theme.alpha(Theme.control, 0)
  border.width: popup ? 1 : 0
  border.color: critical ? Theme.crit : hover.hovered ? Theme.bg3 : Theme.bg2
  Behavior on border.color { CAnim {} }
  Behavior on color { enabled: !card.popup; CAnim {} }

  HoverHandler { id: hover }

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
      else card.expanded = true
    }
  }

  // the picture, or a bell: the text starts at the same place on every card
  Item {
    x: Theme.sp.md
    y: card.pad
    width: card.side
    height: card.side
    opacity: card.low ? 0.6 : 1
    Image {
      id: image
      anchors.fill: parent
      source: card.picture
      sourceSize: Qt.size(2 * width, 2 * height)
      fillMode: Image.PreserveAspectCrop
      asynchronous: true
    }
    Icon {
      visible: card.picture === "" || image.status === Image.Error
      anchors.centerIn: parent
      glyph: "\u{f009a}"
      size: Theme.iconLg
      color: card.critical ? Theme.crit : Theme.textLow
    }
  }

  Column {
    id: content
    x: Theme.sp.md + card.side + Theme.sp.md
    y: card.pad
    width: card.width - x - Theme.sp.md
    spacing: Theme.sp.xxs

    // title                          app · when, or ×
    Item {
      width: parent.width
      height: card.lone ? Math.max(card.side, title.height) : title.height

      Label {
        id: title
        y: Math.round((parent.height - height) / 2)
        width: parent.width - Math.max(meta.width, Theme.ctl.sm) - Theme.sp.sm
        text: card.notif?.summary || card.notif?.appName || "notification"
        color: card.critical ? Theme.crit : card.low ? Theme.textMid : Theme.textHi
        font.pixelSize: Theme.fontSize
        font.bold: !card.low
        wrapMode: Text.Wrap
        maximumLineCount: 2
      }
      Label {
        id: meta
        anchors.right: parent.right
        y: title.y + title.baselineOffset - baselineOffset
        width: Math.min(implicitWidth, 130)
        text: (card.grouped || !card.notif?.appName ? "" : card.notif.appName + " · ") + Notifs.ago(card.notif, clock.date.getTime())
        color: Theme.textLow
        font.pixelSize: Theme.textXs
        elide: Text.ElideLeft             // the time is always there
        opacity: hover.hovered ? 0 : 1
        Behavior on opacity { Anim { kind: "hover" } }
      }
      Button {
        anchors.right: parent.right
        anchors.rightMargin: -Theme.sp.xs
        y: Math.round(meta.y + (meta.height - height) / 2)
        size: Theme.ctl.sm
        ghost: true
        raised: !card.popup
        danger: true
        icon: "\u{f0156}"
        opacity: hover.hovered ? 1 : 0
        onClicked: card.notif?.dismiss()
      }
    }

    Item {
      id: bodyBox
      visible: words.text !== ""
      width: parent.width
      height: words.implicitHeight
      clip: true
      Behavior on height { enabled: hover.hovered; Anim { kind: "list" } }
      Label {
        id: words
        width: parent.width
        // no pictures: Qt would fetch them from the web
        text: (card.notif?.body ?? "").replace(/<(?=\s*img\b)/gi, "&lt;").replace(/\n/g, "<br>")
        textFormat: Text.StyledText
        color: card.low ? Theme.textMid : Theme.fg2
        linkColor: Theme.bright(Theme.blue)
        wrapMode: Text.Wrap
        maximumLineCount: card.expanded ? 12 : 2
        lineHeight: 1.1
        onLinkActivated: link => Qt.openUrlExternally(link)
      }
    }

    Meter {
      id: meter
      visible: card.notif?.hints?.value !== undefined
      width: parent.width
      value: (card.notif?.hints?.value ?? 0) / 100
      fill: card.critical ? Theme.crit : Theme.hue.notifs
    }

    // the actions: just words, their first letter under the text's
    Flow {
      id: actions
      visible: card.buttons.length > 0
      x: -Theme.sp.sm
      width: parent.width + 2 * Theme.sp.sm
      topPadding: Theme.sp.xxs
      Repeater {
        model: card.buttons
        Button {
          required property var modelData
          size: Theme.ctl.sm
          padding: Theme.sp.sm
          ghost: true
          raised: !card.popup
          text: modelData.text
          textColor: hovered ? Theme.accent : Theme.textMid
          onClicked: modelData.invoke()   // (as above)
        }
      }
    }
  }

  // Popup: how long it stays. Not a Timer: hovering the card pauses it.
  // (time, not motion: it runs with reduced motion too)
  readonly property int total: popup && notif ? Notifs.timeout(notif) : 0
  property real elapsed: 0
  NumberAnimation on elapsed {
    id: countdown
    running: card.total > 0
    paused: running && hover.hovered
    from: 0
    to: 1
    duration: card.total
    onFinished: card.hide()
  }

  // A replacement (same id, new text) starts the countdown over.
  Connections {
    target: card.notif
    function onSummaryChanged() { if (card.total > 0) countdown.restart() }
    function onBodyChanged() { if (card.total > 0) countdown.restart() }
  }

  SystemClock {
    id: clock
    precision: SystemClock.Minutes
  }
}
