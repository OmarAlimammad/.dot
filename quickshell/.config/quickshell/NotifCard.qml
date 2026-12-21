// NotifCard.qml — one notification, as a popup or in the history panel:
//
//   ▌ 󰈹 Brave · 2m                       ×   app, when; × on hover
//   ▌ [img]  Summary in bold
//   ▌        Body text, links work
//   ▌        ▬▬▬▬▬▬▬▬▬▬──────                  progress (the "value" hint)
//   ▌        [ Open ]  [ Mark read ]           actions (no inline reply)
//   ▔▔▔▔▔▔▔▔▔▔▔▔▔▔▔▔▔                          popup: time left, pauses on hover
//
// The bar on the left is the urgency: dim (low), aqua (normal), red (critical).
// Click = the app's default action (usually "show me"), or hide the popup.
// Right-click or × = dismiss for good.

import QtQuick
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.Notifications

Rectangle {
  id: card

  required property Notification notif
  property bool popup: true
  readonly property bool low: notif?.urgency === NotificationUrgency.Low
  readonly property bool critical: notif?.urgency === NotificationUrgency.Critical
  readonly property color accent: critical ? Theme.redB : low ? Theme.bg3 : Theme.aqua
  readonly property var defaultAction: notif?.actions.find(a => a.identifier === "default") ?? null
  readonly property var buttons: notif?.actions.filter(a => a.identifier !== "default" && a.text !== "") ?? []

  signal hide()

  // The picture on the left: the notification's own image, else the app's
  // icon; names that aren't in the icon theme are left out (no placeholder).
  function resolve(v) {
    if (!v) return ""
    if (v.startsWith("image://icon/")) return Quickshell.iconPath(v.substr(13), true)
    if (v.startsWith("/")) return "file://" + v
    if (v.includes("://")) return v
    return Quickshell.iconPath(v, true)
  }
  readonly property string picture: resolve(notif?.image) || resolve(notif?.appIcon)
                                    || resolve(notif?.desktopEntry)

  width: 360
  implicitHeight: content.implicitHeight + 2 * 12 + (popup ? 2 : 0)
  color: popup ? Theme.barBg : Theme.bg0
  border.width: Theme.border
  border.color: hover.hovered ? Theme.bg2 : Theme.bg1
  Behavior on border.color { ColorAnimation { duration: 120 } }

  HoverHandler { id: hover }

  // urgency stripe
  Rectangle {
    x: 0; y: 0
    width: 3
    height: parent.height
    color: card.accent
  }

  MouseArea {
    anchors.fill: parent
    acceptedButtons: Qt.LeftButton | Qt.RightButton
    cursorShape: card.defaultAction ? Qt.PointingHandCursor : Qt.ArrowCursor
    onClicked: e => {
      if (e.button === Qt.RightButton) { card.notif?.dismiss(); return }
      if (card.defaultAction) {
        card.defaultAction.invoke()
        if (!card.notif?.resident) card.notif?.dismiss()
      } else if (card.popup) card.hide()
    }
  }

  Column {
    id: content
    x: 3 + 12
    y: 12
    width: card.width - x - 14
    spacing: 6

    // app · when                                  ×
    Item {
      width: parent.width
      height: 16

      Row {
        spacing: 6
        anchors.verticalCenter: parent.verticalCenter

        Text {
          text: (card.notif?.appName || "notification") + "  ·  " + Notifs.ago(card.notif, clock.date.getTime())
          color: Theme.gray
          font.family: Theme.font
          font.pixelSize: Theme.textSm
          renderType: Text.NativeRendering
          anchors.verticalCenter: parent.verticalCenter
        }
      }

      // ×
      Text {
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        text: "\u{f0156}"
        color: closeMouse.containsMouse ? Theme.redB : Theme.fg4
        opacity: hover.hovered ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 120 } }
        font.family: Theme.font
        font.pixelSize: Theme.fontSize
        renderType: Text.NativeRendering
        MouseArea {
          id: closeMouse
          anchors.fill: parent
          anchors.margins: -4
          hoverEnabled: true
          onClicked: card.notif?.dismiss()
        }
      }
    }

    Row {
      width: parent.width
      spacing: 12

      Image {
        id: image
        visible: source != "" && status === Image.Ready
        source: card.picture
        width: 40
        height: 40
        sourceSize: Qt.size(80, 80)
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
      }

      Column {
        width: parent.width - (image.visible ? image.width + parent.spacing : 0)
        spacing: 4

        Text {
          width: parent.width
          text: card.notif?.summary ?? ""
          textFormat: Text.PlainText
          color: card.low ? Theme.fg4 : Theme.fg0
          font.family: Theme.font
          font.pixelSize: Theme.fontSize
          font.bold: true
          wrapMode: Text.Wrap
          maximumLineCount: 2
          elide: Text.ElideRight
          renderType: Text.NativeRendering
        }

        Text {
          visible: text !== ""
          width: parent.width
          text: (card.notif?.body ?? "").replace(/\n/g, "<br>")
          textFormat: Text.StyledText
          color: card.low ? Theme.fg4 : Theme.fg1
          linkColor: Theme.blueB
          font.family: Theme.font
          font.pixelSize: Theme.textMd
          wrapMode: Text.Wrap
          maximumLineCount: card.popup ? 4 : 12
          elide: Text.ElideRight
          lineHeight: 1.1
          renderType: Text.NativeRendering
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
      spacing: 6
      Repeater {
        model: card.buttons
        Rectangle {
          required property var modelData
          width: label.implicitWidth + 24
          height: 26
          color: btn.containsMouse ? Theme.bg2 : Theme.bg1
          Behavior on color { ColorAnimation { duration: 100 } }
          Text {
            id: label
            anchors.centerIn: parent
            text: modelData.text
            color: Theme.fg1
            font.family: Theme.font
            font.pixelSize: Theme.textSm
            font.bold: true
            renderType: Text.NativeRendering
          }
          MouseArea {
            id: btn
            anchors.fill: parent
            hoverEnabled: true
            onClicked: {
              modelData.invoke()
              if (!card.notif?.resident) card.notif?.dismiss()
            }
          }
        }
      }
    }
  }

  // Popup: a line along the bottom that runs out with the timeout. Hovering
  // the card pauses it.
  Rectangle {
    id: timeLeft
    readonly property int total: card.popup && card.notif ? Notifs.timeout(card.notif) : 0
    visible: total > 0
    anchors.bottom: parent.bottom
    anchors.bottomMargin: Theme.border
    x: 3
    height: 2
    width: (card.width - 3 - Theme.border) * progress
    color: card.accent
    opacity: 0.6
    property real progress: 1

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
