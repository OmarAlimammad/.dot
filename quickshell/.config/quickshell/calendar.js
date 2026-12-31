.pragma library
// calendar.js — the calendar's date sums and its file format; no UI, no state
// (that's Cal.qml).
//
// One event per line in ~/.local/share/calendar/events.txt, easy to edit by hand:
//
//   2026-12-24 15:00 once dentist
//   2026-12-28 - weekly gym                       "-" = all day
//   2026-12-28 09:00 weekly!2027-01-04 class      … but not on that day
//
// Lines that aren't events (comments, blank ones) are kept as they are.

const REPEATS = ["once", "weekly", "monthly", "yearly"]
const LEAD = 10          // minutes before an event with a time
const ALL_DAY_AT = 9     // the hour an all-day event is announced
const MIN = 60000

function pad(n) { return (n < 10 ? "0" : "") + n }
function key(d) { return String(d.getFullYear()).padStart(4, "0") + "-" + pad(d.getMonth() + 1) + "-" + pad(d.getDate()) }
function date(k) { const p = k.split("-").map(Number); return new Date(p[0], p[1] - 1, p[2]) }
function valid(k) { return /^\d{4}-\d\d-\d\d$/.test(k) && key(date(k)) === k }
function addDays(k, n) { const d = date(k); return key(new Date(d.getFullYear(), d.getMonth(), d.getDate() + n)) }
function daysIn(y, m) { return new Date(y, m + 1, 0).getDate() }
// n months on; `day` is the one wanted, or the month's last if it hasn't got it
function addMonths(k, n, day) {
  const d = date(k), to = new Date(d.getFullYear(), d.getMonth() + n, 1)
  return key(new Date(to.getFullYear(), to.getMonth(), Math.min(day, daysIn(to.getFullYear(), to.getMonth()))))
}
// whole days from a to b (rounded: a day can have 23 or 25 hours)
function between(a, b) { return Math.round((date(b) - date(a)) / 86400000) }

// ── the file ──────────────────────────────────────────────────────────────
function parseLine(line, i) {
  const m = /^(\d{4}-\d\d-\d\d)\s+(\d\d:\d\d|-)\s+(once|weekly|monthly|yearly)((?:!\d{4}-\d\d-\d\d)*)\s+(\S.*)$/.exec(line.trim())
  if (!m || !valid(m[1]) || (m[2] !== "-" && !validTime(m[2]))) return null
  return { line: i, date: m[1], time: m[2] === "-" ? "" : m[2], repeat: m[3],
           except: m[4].split("!").filter(x => x !== ""), text: m[5] }
}
function validTime(t) { const p = t.split(":").map(Number); return p[0] < 24 && p[1] < 60 }
function format(e) {
  return [e.date, e.time || "-", e.repeat + (e.except ?? []).map(x => "!" + x).join(""),
          e.text.replace(/\s+/g, " ").trim()].join(" ")
}
function parse(lines) { return lines.map(parseLine).filter(e => e !== null) }

// ── what's on ─────────────────────────────────────────────────────────────
function occurs(e, k) {
  if (k < e.date || e.except.includes(k)) return false
  if (k === e.date) return true
  if (e.repeat === "once") return false
  if (e.repeat === "weekly") return between(e.date, k) % 7 === 0
  // the 31st (or 29 February) falls on the last day of a shorter month
  const from = date(e.date), d = date(k)
  if (e.repeat === "yearly" && d.getMonth() !== from.getMonth()) return false
  return d.getDate() === Math.min(from.getDate(), daysIn(d.getFullYear(), d.getMonth()))
}
// a day's events: all-day ones first, then by time
function on(events, k) {
  return events.filter(e => occurs(e, k))
    .sort((a, b) => a.time < b.time ? -1 : a.time > b.time ? 1 : a.line - b.line)
}
function startOf(e, k) {
  const d = date(k)
  if (e.time) { const p = e.time.split(":").map(Number); d.setHours(p[0], p[1], 0, 0) }
  return d
}
// the next one that hasn't started, within `days`: { e, day } or null
function next(events, now, days) {
  for (let i = 0, k = key(now); i <= days; i++, k = addDays(k, 1))
    for (const e of on(events, k))
      if (!e.time ? i > 0 : startOf(e, k) > now) return { e: e, day: k }
  return null
}

// ── typing one ────────────────────────────────────────────────────────────
// "15:00 dentist", "9.30 class", "3pm call"; no time = all day
function parseInput(s) {
  const t = s.replace(/\s+/g, " ").trim()
  let m = /^(\d{1,2})[:.](\d\d)(?:\s?(am|pm))?(?:\s+(.*))?$/i.exec(t)
  let h, min, half, text
  if (m) { h = +m[1]; min = +m[2]; half = m[3]; text = m[4] }
  else if ((m = /^(\d{1,2})\s?(am|pm)(?:\s+(.*))?$/i.exec(t))) { h = +m[1]; min = 0; half = m[2]; text = m[3] }
  if (!m) return { time: "", text: t }
  if (half) {
    if (h < 1 || h > 12) return { time: "", text: t }
    h = h % 12 + (half.toLowerCase() === "pm" ? 12 : 0)
  }
  if (h > 23 || min > 59) return { time: "", text: t }
  return { time: pad(h) + ":" + pad(min), text: text ?? "" }
}

// The same after a day, as typed in the menu: "fri 15:00 dentist", "24 dec",
// "every mon gym". A short day name counts once there's a space after it
// ("mon" may become "monitor"). Without a year it's the next one; "fri" on a
// Friday is in a week. { day, time, text, repeat }, or null: no day in it.
const WEEKDAYS = ["sunday", "monday", "tuesday", "wednesday", "thursday", "friday", "saturday"]
const MONTHS = ["january", "february", "march", "april", "may", "june", "july", "august", "september", "october", "november", "december"]
function parseDay(s, today) {
  const t = s.replace(/\s+/g, " ").replace(/^ /, "")
  const from = date(today)
  let m, day = "", rest = "", repeat = "once"
  if ((m = /^(\d{4}-\d\d-\d\d)(?: (.*))?$/.exec(t))) {
    if (valid(m[1])) { day = m[1]; rest = m[2] }
  } else if ((m = /^(today|tomorrow)(?: (.*))?$/i.exec(t))) {
    day = addDays(today, m[1].toLowerCase() === "today" ? 0 : 1); rest = m[2]
  } else if ((m = /^(?:(\d{1,2}) ([a-z]{3,})|([a-z]{3,}) (\d{1,2}))(?: (\d{4}))?(?: (.*))?$/i.exec(t))
             && MONTHS.some(x => x.startsWith((m[2] ?? m[3]).toLowerCase()))) {
    const mon = MONTHS.findIndex(x => x.startsWith((m[2] ?? m[3]).toLowerCase())), d = +(m[1] ?? m[4])
    const first = m[5] ? +m[5] : from.getFullYear()
    // (29 February: up to eight years off)
    for (let y = first; y <= (m[5] ? first : first + 8) && day === ""; y++) {
      const k = String(y).padStart(4, "0") + "-" + pad(mon + 1) + "-" + pad(d)
      if (valid(k) && (m[5] || k >= today)) day = k
    }
    rest = m[6]
  } else if ((m = /^(every )?([a-z]{3,})( .*)?$/i.exec(t))) {
    const w = m[2].toLowerCase(), i = WEEKDAYS.findIndex(x => x.startsWith(w))
    if (i < 0 || (m[3] === undefined && w !== WEEKDAYS[i])) return null
    day = addDays(today, (i - from.getDay() + 6) % 7 + 1); rest = m[3]
    if (m[1]) repeat = "weekly"
  }
  if (day === "") return null
  const i = parseInput(rest ?? "")
  return { day: day, time: i.time, text: i.text, repeat: repeat }
}
// when an event comes next, today included; one that's over: when it was; "" = never again
function upcoming(e, today) {
  if (e.repeat === "once") return e.date
  for (let i = 0, k = e.date > today ? e.date : today; i < 800; i++, k = addDays(k, 1)) if (occurs(e, k)) return k
  return ""
}

// ── words ─────────────────────────────────────────────────────────────────
function days(today, k) {
  const n = between(today, k)
  return n === 0 ? "today" : n === 1 ? "tomorrow" : n === -1 ? "yesterday"
       : n > 0 ? "in " + n + " days" : -n + " days ago"
}
function until(ms) {
  const m = Math.ceil(ms / MIN)
  if (m <= 0) return "now"
  if (m < 60) return "in " + m + " min"
  const h = Math.floor(m / 60)
  return "in " + h + " h" + (m % 60 ? " " + m % 60 + " min" : "")
}

// ── reminders ─────────────────────────────────────────────────────────────
// Everything whose reminder came up after `last`, up to `now` (both ms).
// Added when its reminder was already past (`late`: "<line text>")? Then it
// comes at the start instead.
function due(events, last, now, late) {
  const out = []
  // two months back is enough for "missed while the laptop was off"
  const first = key(new Date(Math.max(last, now - 62 * 86400000)))
  const end = addDays(key(new Date(now)), 1)       // 00:05 is announced the day before
  for (let k = first; k <= end; k = addDays(k, 1))
    for (const e of on(events, k)) {
      const start = startOf(e, k).getTime()
      const at = !e.time ? date(k).setHours(ALL_DAY_AT, 0, 0, 0)
               : late && late[format(e)] === k ? start : start - LEAD * MIN
      if (at <= last || at > now) continue
      const missed = e.time ? now - start >= 5 * MIN : k !== key(new Date(now))
      out.push({ e: e, day: k, start: start, missed: missed })
    }
  return out
}
