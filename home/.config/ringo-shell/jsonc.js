.pragma library

// Throws on anything that is not JSON with comments and trailing commas.
function parse(text) { return JSON.parse(stripTrailingCommas(stripComments(text))) }

// Comments become spaces, so an index into the result is one into the text; strings
// are left alone.
function stripComments(text) {
    return text.replace(/"(?:[^"\\]|\\.)*"|\/\/[^\n]*|\/\*[^]*?(?:\*\/|$)/g,
                        m => m[0] === "/" ? m.replace(/[^\n]/g, " ") : m)
}

// JSONC also permits a trailing comma; remove only commas outside strings
// that are followed by a closing brace or bracket.
function stripTrailingCommas(text) {
    let out = ""
    let inString = false
    let escaped = false
    for (let i = 0; i < text.length; i++) {
        const c = text.charAt(i)
        if (inString) {
            out += c
            if (escaped) escaped = false
            else if (c === "\\") escaped = true
            else if (c === "\"") inString = false
            continue
        }
        if (c === "\"") {
            inString = true
            out += c
            continue
        }
        if (c === ",") {
            let j = i + 1
            while (j < text.length && /\s/.test(text.charAt(j))) j++
            if (text.charAt(j) === "}" || text.charAt(j) === "]") continue
        }
        out += c
    }
    return out
}

// The text with these settings changed and everything else, comments included, as it
// was. null when it has no closing brace.
function edit(text, changes) {
    let next = text
    for (const key in changes) {
        const serialized = JSON.stringify(changes[key])
        // Only a key that starts a line; a string value may hold commas. Found in the text
        // without its comments, whose indexes are the same. Every duplicate is rewritten:
        // JSON.parse keeps the last.
        const pattern = new RegExp('^(\\s*"' + key + '"\\s*:\\s*)("(?:[^"\\\\\\n]|\\\\.)*"|[^,\\n}]*[^,\\s}])', "gm")
        const bare = stripComments(next)
        let out = "", done = 0
        for (let m = pattern.exec(bare); m; m = pattern.exec(bare)) {
            out += next.slice(done, m.index + m[1].length) + serialized
            done = pattern.lastIndex
        }
        if (done > 0) {
            next = out + next.slice(done)
            continue
        }
        const close = bare.lastIndexOf("}")
        if (close < 0) return null
        const end = bare.slice(0, close).replace(/\s+$/, "").length // after the last value, before a comment on it
        next = next.slice(0, end) + ("{,".includes(bare[end - 1]) ? "" : ",")
             + next.slice(end, close).replace(/\s+$/, "") + '\n  "' + key + '": ' + serialized + '\n' + next.slice(close)
    }
    return next
}
