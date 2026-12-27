.pragma library
// near.js — the search bar's guesses, for when nothing fits as it's typed
// (Menus.qml): letters left out, and typos.

// The letters of q in order in the name, close together and from the start of
// a word ("brdgs": bridges.cpp), or the first letters of its words ("lw"):
// 2 from its very start, 1 further on, 0 not at all.
function letters(name, words, q) {
  if (q.length < 2) return 0
  if (words.map(w => w[0]).join("").startsWith(q)) return 2
  for (let from = 0; from < name.length; from++) {
    if (name[from] !== q[0] || (from > 0 && letter(name[from - 1]))) continue
    let i = 0, at = from
    for (; at < name.length && i < q.length; at++) if (name[at] === q[i]) i++
    if (i === q.length && at - from <= 2 * q.length) return from === 0 ? 2 : 1
  }
  return 0
}
// (quickshell's engine has no \p{L})
function letter(c) { return c.toLowerCase() !== c.toUpperCase() || (c >= "0" && c <= "9") }

// How many mistakes (a letter wrong, missing, too many, or two swapped)
// between q and the name, 0 if none; -1 = too many. Every word of q has to be
// the start of one of the words. One mistake in a word from `least` letters on,
// two from eight.
function typos(words, q, least) {
  let all = 0
  for (const p of q.split(/\s+/)) {
    const most = p.length >= 8 ? 2 : p.length >= least ? 1 : 0
    let best = most + 1
    for (const w of words) if (best > 0) best = Math.min(best, start(w, p, best - 1))
    if (best > most) return -1
    all += best
  }
  return all
}

// … between p and the start of one word (all of it, if it's shorter); past
// `most` it's most + 1. The first letter is right, or swapped with the second.
function start(w, p, most) {
  if (w.startsWith(p)) return 0
  if (most < 1 || w.length < p.length - most) return most + 1
  if (w[0] !== p[0] && !(w[0] === p[1] && w[1] === p[0])) return most + 1
  const n = Math.min(w.length, p.length + most)
  let before = [], last = []
  for (let j = 0; j <= n; j++) last.push(j)
  for (let i = 1; i <= p.length; i++) {
    const row = [i]
    for (let j = 1; j <= n; j++) {
      let d = Math.min(last[j] + 1, row[j - 1] + 1, last[j - 1] + (p[i - 1] === w[j - 1] ? 0 : 1))
      if (i > 1 && j > 1 && p[i - 1] === w[j - 2] && p[i - 2] === w[j - 1]) d = Math.min(d, before[j - 2] + 1)
      row.push(d)
    }
    before = last
    last = row
  }
  let best = most + 1
  for (let j = Math.min(n, p.length); j <= n; j++) best = Math.min(best, last[j])
  return best
}
