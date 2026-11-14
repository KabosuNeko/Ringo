.pragma library

// Notification bodies are untrusted text from any app or website. Escape every
// tag the sender put in (no remote <img>, no injected links), then turn
// markdown [label](https://...) into a link; other URL schemes stay plain text.
function notificationBody(body) {
    if (!body) return ""
    return String(body)
        .replace(/&/g, "&amp;")
        .replace(/</g, "&lt;")
        .replace(/>/g, "&gt;")
        .replace(/\[([^\]]+)\]\((https?:\/\/[^)\s"']+)\)/g, '<a href="$2">$1</a>')
}
