.pragma library
// highlight.js — colours the code of a template (Menus.qml, SearchPreview.qml).
//
// html(text, colours) gives Qt's StyledText. One pass over the text, no
// grammar: comments, strings, numbers, keywords, types, function names and
// preprocessor lines. Made for C++; other C-like languages, Python, shell and
// Lua come out right for the most part.

const words = s => new Set(s.split(" "))

const keywords = {
  c: words("alignas alignof asm break case catch class co_await co_return co_yield concept const consteval constexpr constinit const_cast continue decltype default delete do dynamic_cast else enum explicit export extern final finally fn for friend func function goto if impl import inline interface let match mut mutable namespace new noexcept operator override package private protected public pub register reinterpret_cast requires return sizeof static static_assert static_cast struct switch template this thread_local throw throws try typedef typeid typename union use using var virtual volatile while async await of in instanceof extends implements"),
  hash: words("and as assert async await break case class continue def del do done elif else elseif end esac except exec export fi finally for from function global if import in is lambda local nonlocal not or pass raise repeat return self set then try until while with yield"),
}
const types = words("auto bool boolean byte char char8_t char16_t char32_t double float int long short signed string unsigned void wchar_t size_t ssize_t ll ull ld pii pll vi vll array bitset complex deque function list map multimap multiset optional pair priority_queue queue set span stack string_view tuple unordered_map unordered_multimap unordered_multiset unordered_set variant vector ordered_set mt19937 mt19937_64 ostream istream ifstream ofstream stringstream i8 i16 i32 i64 u8 u16 u32 u64 f32 f64 usize isize str dict number")
const constants = words("true false nullptr NULL null undefined None True False nil INT_MAX INT_MIN LLONG_MAX LLONG_MIN")

// '#' starts a comment (Python, shell …) unless it looks like C
function cLike(text) {
  return /^\s*#\s*(include|define|pragma|ifn?def)\b/m.test(text) || /[;{}]\s*(\/\/.*)?$/m.test(text) || /^\s*(\/\/|\/\*)/m.test(text)
}

// Text for StyledText: it reads tags and drops extra spaces and line ends.
function plain(s) {
  return s.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;").replace(/"/g, "&quot;")
          .replace(/\t/g, "    ")
          .replace(/\n +| {2,}/g, m => m.replace(/ /g, "&nbsp;"))
          .replace(/\n/g, "<br>")
}

function html(text, colours) {
  const c = cLike(text)
  const kw = c ? keywords.c : keywords.hash
  // names the text declares itself are types too
  const own = new Set()
  let m                               // (Qt has no matchAll)
  const names = /\b(?:struct|class|enum(?:\s+class)?|union|typename|using)\s+([A-Za-z_]\w*)/g
  while ((m = names.exec(text)) !== null)
    if (m[1] !== "namespace") own.add(m[1])

  const comment = c ? "\\/\\/[^\\n]*|\\/\\*[\\s\\S]*?(?:\\*\\/|(?![\\s\\S]))" : "#[^\\n]*|--(?=\\s)[^\\n]*"
  const directive = c ? "^[ \\t]*#[ \\t]*\\w+" : "(?!)"
  const string = "\"\"\"[\\s\\S]*?(?:\"\"\"|(?![\\s\\S]))|\"(?:\\\\.|[^\"\\\\\\n])*\"?|'(?:\\\\.|[^'\\\\\\n])*'?|`[^`]*`?"
  const number = "\\b(?:0[xXbB][\\da-fA-F']+|\\d[\\d']*(?:\\.\\d*)?(?:[eE][+-]?\\d+)?)[a-zA-Z]*"
  const re = new RegExp(`(${comment})|(${directive})|(${string})|(${number})|([A-Za-z_]\\w*)`, "gm")

  let out = ""
  let last = 0
  while ((m = re.exec(text)) !== null) {
    if (m[0] === "") { re.lastIndex++; continue }
    const piece = m[0]
    let colour = ""
    if (m[1] !== undefined) colour = colours.comment
    else if (m[2] !== undefined) {
      colour = colours.directive
      // #include <…>: the file is a string
      const file = text.substr(m.index + piece.length).match(/^[ \t]*<[^>\n]*>/)
      if (file && /include/.test(piece)) {
        out += plain(text.substring(last, m.index)) + paint(piece, colour) + paint(file[0], colours.string)
        last = re.lastIndex = m.index + piece.length + file[0].length
        continue
      }
    }
    else if (m[3] !== undefined) colour = colours.string
    else if (m[4] !== undefined) colour = colours.number
    else {
      const next = text.substr(m.index + piece.length, 40)
      if (constants.has(piece)) colour = colours.number
      else if (own.has(piece)) colour = colours.type
      else if (types.has(piece) && !/[.>]/.test(text[m.index - 1] ?? "")
               && !(/^\s*\(/.test(next) && !/^(int|long|double|float|char|bool|string|ll)$/.test(piece))) colour = colours.type
      else if (kw.has(piece)) colour = colours.keyword
      else if (/^\s*\(/.test(next)) colour = colours.call
    }
    out += plain(text.substring(last, m.index))
    out += colour === "" ? plain(piece) : paint(piece, colour)
    last = m.index + piece.length
  }
  return out + plain(text.substring(last))
}
function paint(s, colour) { return `<font color="${colour}">${plain(s)}</font>` }
