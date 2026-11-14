.pragma library

// The launcher's calculator. The expression is run through Function(), so the
// character check below is what keeps arbitrary code out: after the known Math
// names are stripped, only digits, operators, parentheses and spaces may remain.
function evaluateMath(text) {
    if (!text) return null
    let t = text.trim()
    if (t.length < 2) return null
    if (t.startsWith("?")) return null

    let isExplicit = t.startsWith("=")
    let expr = isExplicit ? t.slice(1).trim() : t
    if (expr.length === 0) return null

    if (/^[a-zA-Z]+:\/\//.test(expr) || expr.startsWith("/") || expr.startsWith("~")) return null

    let hasMathOp = /[+\-*/%^]/.test(expr) || /^(sqrt|abs|sin|cos|tan|log|ln|pow)\b/i.test(expr)
    if (!isExplicit && !hasMathOp) return null

    let clean = expr
        .replace(/×/g, "*")
        .replace(/÷/g, "/")
        .replace(/\^/g, "**")
        .replace(/\bpi\b/gi, "Math.PI")
        .replace(/\b(sin|cos|tan)\(/gi, (m, f) => "Math." + f.toLowerCase() + "(")
        // log is base 10 as on a calculator; ln is the natural log (after log, so
        // the Math.log it writes is not matched again)
        .replace(/\blog\(/gi, "Math.log10(")
        .replace(/\bln\(/gi, "Math.log(")
        .replace(/\be\b/gi, "Math.E")
        .replace(/\bsqrt\(([^)]+)\)/gi, "Math.sqrt($1)")
        .replace(/\babs\(([^)]+)\)/gi, "Math.abs($1)")
        .replace(/\bround\(([^)]+)\)/gi, "Math.round($1)")
        .replace(/\bpow\(([^,]+),([^)]+)\)/gi, "Math.pow($1,$2)")
        .replace(/(\d+(?:\.\d+)?)\s*%\s*(?:of)?\s*(\d+(?:\.\d+)?)/gi, "($1/100 * $2)")
        .replace(/(\d+(?:\.\d+)?)\s*%/g, "($1/100)")

    let check = clean.replace(/Math\.(PI|E|sqrt|abs|round|pow|sin|cos|tan|log10|log)/g, "")
    if (/[^0-9.+\-*/%(),\s]/.test(check)) return null

    try {
        let res = Function('"use strict"; return (' + clean + ')')()
        if (typeof res === 'number' && !isNaN(res) && isFinite(res)) {
            let formatted = (Math.round(res * 1000000) / 1000000).toString()
            return {
                expression: expr,
                result: formatted
            }
        }
    } catch (e) {
        return null
    }
    return null
}
