.pragma library
// code.js — colours for a piece of code (PreviewPart.qml: the templates), the
// ones nvim gives it (gruvbox.nvim). It only looks at the words, it doesn't
// understand the code: C and C++, Python, shell scripts, and near enough for
// what looks like them.
//
// styled(text, colours) → the text for Text.StyledText. colours: { keyword,
// type, string, number, comment, call, directive, operator }.

function words(s) { const o = Object.create(null); for (const w of s.split(" ")) o[w] = true; return o }

const C_LIKE = {
  comment: "\\/\\/[^\\n]*|\\/\\*[\\s\\S]*?(?:\\*\\/|$)",
  directive: "^[ ]*#[ ]*(?:include[^\\n]*|\\w+)",
  keyword: words("alignas alignof and asm async await auto break case catch class co_await co_return co_yield concept const const_cast consteval constexpr constinit continue decltype default delete do dynamic_cast else enum explicit export extends extern final finally fn for friend function goto if implements import in inline interface let mutable namespace new noexcept not operator or override package private protected public register reinterpret_cast requires return sizeof static static_assert static_cast struct super switch template this throw throws try typedef typeid typename union using var virtual volatile while xor yield"),
  type: words("bool boolean byte char char8_t char16_t char32_t double float int int8_t int16_t int32_t int64_t __int128 long short signed size_t ssize_t string uint8_t uint16_t uint32_t uint64_t unsigned void wchar_t array bitset deque function list map multimap multiset optional pair priority_queue queue set stack string_view tuple unordered_map unordered_set variant vector ll ull ld pii pll vi vll mt19937 mt19937_64 istream ostream String Integer Long Object"),
  value: words("true false nullptr NULL null undefined"),
}
const PYTHON = {
  comment: "#[^\\n]*",
  directive: "^[ ]*@[\\w.]+",
  keyword: words("and as assert async await break case class continue def del elif else except finally for from global if import in is lambda match nonlocal not or pass raise return try while with yield"),
  type: words("bool bytes complex dict float frozenset int list object set str tuple type"),
  value: words("True False None"),
}
const SHELL = {
  comment: "^#[^\\n]*|[ ]#[^\\n]*",
  directive: "\\$\\{?[\\w@#?*!]+\\}?",
  keyword: words("break case continue do done elif else esac exit export fi for function if in local readonly return select shift source then trap until while"),
  type: words(""),
  value: words("true false"),
}

function language(text) {
  if (/^#!.*\b(ba|z|da)?sh\b/.test(text)) return SHELL
  if (/^#!.*python/.test(text)) return PYTHON
  // a line that ends like one of C's
  if (/[;{}]\s*(\/\/.*)?$/m.test(text) || /^\s*#\s*(include|define|pragma)\b/m.test(text)) return C_LIKE
  if (/^\s*(def|class|for|while|if|elif|else|with|try)\b.*:\s*(#.*)?$/m.test(text) || /^\s*(import|from)\s+\w/m.test(text)) return PYTHON
  if (/^\s*(fi|done|esac)\b/m.test(text) || /^\s*\w+=\$?[("'\w]/m.test(text) && /\$[\w({]/.test(text)) return SHELL
  return C_LIKE
}

function safe(s) {
  return s.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;").replace(/ /g, "&nbsp;").replace(/\n/g, "<br>")
}

function styled(text, colours) {
  const l = language(text)
  const strings = (l === PYTHON ? "\"\"\"[\\s\\S]*?(?:\"\"\"|$)|'''[\\s\\S]*?(?:'''|$)|" : "")
    + "\"(?:\\\\.|[^\"\\\\\\n])*\"?" + "|'(?:\\\\.|[^'\\\\\\n])*'?"
  // 1 comment, 2 string, 3 directive, 4 number, 5 word, 6 operators and brackets
  const parts = new RegExp("(" + l.comment + ")|(" + strings + ")|(" + l.directive + ")"
    + "|((?:\\b\\d|\\.\\d)(?:[eEpP][+-]|'(?=\\w)|[\\w.])*)|([A-Za-z_]\\w*)|([-+*/%=<>!&|^~?.,;:()\\[\\]{}]+)", "gm")
  let out = "", at = 0, m
  const put = (s, colour, bold) => {
    if (!colour) { out += safe(s); return }
    out += '<font color="' + colour + '">' + (bold ? "<b>" : "") + safe(s) + (bold ? "</b>" : "") + "</font>"
  }
  while ((m = parts.exec(text)) !== null) {
    if (m[0] === "") { parts.lastIndex++; continue }
    put(text.slice(at, m.index))
    at = m.index + m[0].length
    const w = m[5]
    if (m[1] !== undefined) put(m[0], colours.comment)
    // 'a' is a number to C
    else if (m[2] !== undefined) put(m[0], l === C_LIKE && /^'(\\.[^']*|[^'])'$/.test(m[0]) ? colours.number : colours.string)
    else if (m[3] !== undefined) put(m[0], colours.directive)
    else if (m[4] !== undefined) put(m[0], colours.number)
    else if (m[6] !== undefined) put(m[0], colours.operator)
    else if (l.keyword[w]) put(w, colours.keyword)
    else if (l.value[w]) put(w, colours.number)
    // a type's name is also what makes one: int(x), vector<int> v
    else if (l.type[w]) put(w, colours.type)
    else if (/^ *\(/.test(text.slice(at, at + 4))) put(w, colours.call, true)
    // struct segtree, class Node
    else if (/\b(struct|class|enum|union|typename|namespace)\s+$/.test(text.slice(Math.max(0, m.index - 12), m.index))) put(w, colours.type)
    else put(w)
  }
  put(text.slice(at))
  return out
}
