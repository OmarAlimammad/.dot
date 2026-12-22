// Card.qml — the glass every floating surface is made of (tooltips, panels,
// menus, the OSD, notifications): bg0 at 92%, blurred behind by Hyprland,
// with the same quiet edge as an unfocused window.

import QtQuick

Rectangle {
  color: Theme.card
  radius: Theme.radius
  border.width: Theme.line
  border.color: Theme.cardEdge
}
