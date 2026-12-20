#!/usr/bin/env bash
# The bar's network module (Network.qml) reads one JSON line from this every
# 3 s. Quickshell's Networking module only speaks NetworkManager, and this
# machine uses iwd, so the facts come from ip, /proc and iwctl instead.
#
# {"type":"wifi|ethernet|disconnected","ifname","essid","signal","ip","gw","down","up"}
# down / up are bytes per second.

INTERVAL=3
prev_if= prev_rx=0 prev_tx=0 essid= essid_age=99

while true; do
  # The interface the default route goes through, and its gateway
  read -r gw ifname < <(ip route show default 2>/dev/null | awk '/^default/ {print $3, $5; exit}')

  if [ -z "$ifname" ]; then
    printf '{"type":"disconnected"}\n'
    prev_if= essid=
    sleep "$INTERVAL"; continue
  fi

  ipaddr=$(ip -4 -o addr show dev "$ifname" 2>/dev/null | awk '{sub(/\/.*/, "", $4); print $4; exit}')
  rx=$(<"/sys/class/net/$ifname/statistics/rx_bytes")
  tx=$(<"/sys/class/net/$ifname/statistics/tx_bytes")
  if [ "$ifname" = "$prev_if" ]; then
    down=$(( (rx - prev_rx) / INTERVAL )) up=$(( (tx - prev_tx) / INTERVAL ))
  else
    down=0 up=0 essid_age=99
  fi
  prev_if=$ifname prev_rx=$rx prev_tx=$tx

  if [ -d "/sys/class/net/$ifname/wireless" ]; then
    # Signal: dBm from /proc/net/wireless, -90 … -20 mapped onto 0 … 100%
    dbm=$(awk -v i="$ifname:" '$1 == i {print int($4); exit}' /proc/net/wireless)
    signal=$(( (${dbm:--90} + 90) * 100 / 70 ))
    (( signal < 0 )) && signal=0; (( signal > 100 )) && signal=100
    # The network's name changes rarely: ask iwd every 30 s or on a new interface
    if (( essid_age >= 10 )); then
      essid=$(iwctl station "$ifname" show 2>/dev/null |
        sed -n 's/\x1b\[[0-9;]*m//g; s/^ *Connected network *//p' | sed 's/ *$//')
      essid_age=0
    fi
    essid_age=$((essid_age + 1))
    jq -cn --arg i "$ifname" --arg e "$essid" --argjson s "$signal" --arg ip "$ipaddr" \
      --arg gw "$gw" --argjson d "$down" --argjson u "$up" \
      '{type:"wifi", ifname:$i, essid:$e, signal:$s, ip:$ip, gw:$gw, down:$d, up:$u}'
  else
    jq -cn --arg i "$ifname" --arg ip "$ipaddr" --arg gw "$gw" --argjson d "$down" --argjson u "$up" \
      '{type:"ethernet", ifname:$i, ip:$ip, gw:$gw, down:$d, up:$u}'
  fi

  sleep "$INTERVAL"
done
