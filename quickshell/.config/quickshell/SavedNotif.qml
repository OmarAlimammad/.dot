// SavedNotif.qml — a notification from before quickshell was restarted, read
// back from disk (Notifs.qml). It looks like a real one to NotifCard.qml, but
// the app behind it no longer listens: no actions, no picture of its own.

import QtQuick

QtObject {
  readonly property bool saved: true
  property string session: ""           // the run of quickshell it came in
  property int number: 0                // its id in that run
  property real when: 0                 // ms
  property string appName: ""
  property string appIcon: ""
  property string desktopEntry: ""
  property string summary: ""
  property string body: ""
  property int urgency: 1
  readonly property string image: ""
  readonly property var actions: []
  readonly property var hints: ({})

  function dismiss() { Notifs.dropSaved(this) }
}
