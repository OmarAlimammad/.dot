.pragma library
// calc.js — sums typed into the search bar (Menus.qml): + − × ÷ ^ % (the
// remainder) and brackets. Its own little reader: nothing typed is ever run
// as code.
//
// sum(text) gives the result, or null if the text isn't a whole sum.

function sum(text) {
  const s = text.replace(/\s+/g, "").replace(/×/g, "*").replace(/÷/g, "/").replace(/−/g, "-")
                .replace(/\*\*/g, "^").replace(/(\d)x(?=[\d(])/g, "$1*").replace(/(\d),(?=\d)/g, "$1.")
  if (!/^(?:[\d.+\-*\/%^()]|\de(?=[\d-]))+$/i.test(s) || !/\d[)]*[+\-*\/%^][+\-(]*[\d.]/.test(s)) return null
  if (/^\d{4}-\d\d?-\d\d?$/.test(s)) return null          // a date
  let i = 0
  function atom() {
    if (s[i] === "-") { i++; return -power() }
    if (s[i] === "+") { i++; return power() }
    if (s[i] === "(") {
      i++
      const v = add()
      if (s[i] !== ")") throw 0
      i++
      return v
    }
    const m = s.slice(i).match(/^(\d+\.?\d*|\.\d+)(e-?\d+)?/i)
    if (!m) throw 0
    i += m[0].length
    return parseFloat(m[0])
  }
  function power() {
    const v = atom()
    if (s[i] !== "^") return v
    i++
    return Math.pow(v, power())
  }
  function times() {
    let v = power()
    for (;;) {
      const o = s[i]
      if (o !== "*" && o !== "/" && o !== "%") return v
      i++
      const w = power()
      v = o === "*" ? v * w : o === "/" ? v / w : v % w
    }
  }
  function add() {
    let v = times()
    for (;;) {
      const o = s[i]
      if (o !== "+" && o !== "-") return v
      i++
      const w = times()
      v = o === "+" ? v + w : v - w
    }
  }
  let v
  try { v = add() } catch (e) { return null }
  return i === s.length && isFinite(v) ? v : null
}

// Whole numbers past 2^53 aren't exact any more: said so with a ≈.
function exact(v) { return !(Math.abs(v) > Number.MAX_SAFE_INTEGER) }
function number(v) { return exact(v) ? String(parseFloat(v.toPrecision(Number.isInteger(v) ? 16 : 12))) : String(parseFloat(v.toPrecision(12))) }
function shown(v) { return (exact(v) ? "" : "≈ ") + number(v) }
