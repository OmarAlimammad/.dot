#!/usr/bin/env bash
# Wi-Fi for the settings panel (Settings.qml), through iwd: the facts from its
# D-Bus objects (clean JSON, unlike iwctl's tables), the actions through iwctl.
#
# usage: wifi.sh status                 one JSON line:
#          {available, device, powered, state, scanning,
#           networks: [{name, type, connected, known, signal}]}   strongest first
#        wifi.sh scan | disconnect
#        wifi.sh power on|off
#        wifi.sh connect <name> [passphrase]
#        wifi.sh forget <name>

objs() {
  busctl --system --json=short call net.connman.iwd / \
    org.freedesktop.DBus.ObjectManager GetManagedObjects 2>/dev/null | jq '.data[0]'
}

# the first Wi-Fi device: its object path and its name (wlan0)
o=$(objs)
path=$(jq -r 'to_entries[] | select(.value["net.connman.iwd.Device"]) | .key' <<<"$o" 2>/dev/null | head -1)
dev=$(jq -r --arg p "$path" '.[$p]["net.connman.iwd.Device"].Name.data // empty' <<<"$o" 2>/dev/null)

if [ -z "$path" ]; then
  [ "$1" = status ] && echo '{"available":false}'
  exit 1
fi

# iwctl, never waiting for input
iw() { timeout 20 iwctl "$@" </dev/null 2>&1 | sed 's/\x1b\[[0-9;]*m//g'; return "${PIPESTATUS[0]}"; }

case "$1" in
  status)
    ordered='[]'
    if jq -e --arg p "$path" '.[$p]["net.connman.iwd.Station"]' <<<"$o" >/dev/null; then
      ordered=$(busctl --system --json=short call net.connman.iwd "$path" \
        net.connman.iwd.Station GetOrderedNetworks 2>/dev/null | jq '.data[0] // []')
    fi
    jq -c --arg p "$path" --argjson ord "${ordered:-[]}" '
      .[$p] as $d | . as $all |
      {
        available: true,
        device: $d["net.connman.iwd.Device"].Name.data,
        powered: $d["net.connman.iwd.Device"].Powered.data,
        state: ($d["net.connman.iwd.Station"].State.data // "off"),
        scanning: ($d["net.connman.iwd.Station"].Scanning.data // false),
        networks: [
          $ord[] as [$np, $strength]
          | $all[$np]["net.connman.iwd.Network"] as $n
          | select($n != null)
          | {
              name: $n.Name.data,
              type: $n.Type.data,
              connected: $n.Connected.data,
              known: ($n.KnownNetwork != null),
              # strength is 100 × dBm: -90 … -20 dBm onto 0 … 100%
              signal: (($strength / 100 + 90) * 100 / 70 | floor
                      | if . < 0 then 0 elif . > 100 then 100 else . end)
            }
        ]
      }' <<<"$o"
    ;;
  scan)
    busctl --system call net.connman.iwd "$path" net.connman.iwd.Station Scan >/dev/null 2>&1
    ;;
  disconnect)
    iw station "$dev" disconnect
    ;;
  power)
    [ "$2" = on ] && v=on || v=off
    iw device "$dev" set-property Powered "$v"
    ;;
  connect)
    if [ -n "$3" ]; then iw --passphrase "$3" station "$dev" connect "$2"
    else iw station "$dev" connect "$2"
    fi
    ;;
  forget)
    iw known-networks "$2" forget
    ;;
  *)
    echo "usage: wifi.sh status | scan | disconnect | power on|off | connect <name> [pass] | forget <name>" >&2
    exit 1
    ;;
esac
