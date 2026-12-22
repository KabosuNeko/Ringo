.pragma library

// ~/.config/mimeapps.list: read and set entries of [Default Applications], keeping everything else
function defaultFor(text, mime) {
  let inDefaults = false
  for (const line of text.split("\n")) {
    const t = line.trim()
    if (t.startsWith("[")) { inDefaults = t === "[Default Applications]"; continue }
    if (inDefaults && t.startsWith(mime + "=")) return t.slice(mime.length + 1).split(";")[0]
  }
  return ""
}

function setDefaults(text, mimes, desktop) {
  const lines = text === "" ? [] : text.replace(/\n$/, "").split("\n")
  let start = lines.findIndex(l => l.trim() === "[Default Applications]")
  if (start < 0) {
    if (lines.length > 0) lines.push("")
    lines.push("[Default Applications]")
    start = lines.length - 1
  }
  let end = lines.findIndex((l, i) => i > start && l.trim().startsWith("["))
  if (end < 0) end = lines.length
  const body = lines.slice(start + 1, end).filter(l => !mimes.some(m => l.trim().startsWith(m + "=")))
  while (body.length > 0 && body[body.length - 1].trim() === "") body.pop()
  const set = mimes.map(m => m + "=" + desktop + ";")
  const tail = lines.slice(end)
  return lines.slice(0, start + 1).concat(body, set, tail.length > 0 ? [""] : [], tail).join("\n") + "\n"
}
