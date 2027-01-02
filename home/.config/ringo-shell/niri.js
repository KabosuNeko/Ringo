.pragma library

// Settings as niri config. Only what `saved` holds is written: niri's own files keep the rest.

function str(text) { return '"' + String(text).replace(/\\/g, "\\\\").replace(/"/g, '\\"').replace(/\n/g, " ") + '"' }

function block(name, lines) { return lines.length ? name + " {\n" + lines.map(l => l.replace(/^/gm, "    ")).join("\n") + "\n}" : "" }

function config(s, saved, extra) {
    const has = (...keys) => keys.some(k => k in saved)
    const out = []

    if (has("screenshotDir", "screenshotName"))
        out.push("screenshot-path " + str(s.screenshotDir.replace(/\/+$/, "") + "/" + s.screenshotName + ".png"))
    if (has("cursorTheme", "cursorSize"))
        out.push(block("cursor", ["xcursor-theme " + str(s.cursorTheme), "xcursor-size " + s.cursorSize]))

    const keyboard = []
    if (has("repeatDelay")) keyboard.push("repeat-delay " + s.repeatDelay)
    if (has("repeatRate")) keyboard.push("repeat-rate " + s.repeatRate)
    if (has("numlock")) keyboard.push("numlock " + s.numlock)
    if (has("kbLayout", "kbOptions"))
        keyboard.push(block("xkb", ["layout " + str(s.kbLayout), "options " + str(s.kbOptions)]))
    // a second mouse or touchpad section replaces the first one: it is written whole
    const pointer = speed => ["accel-speed " + speed.toFixed(2), 'accel-profile "' + (s.pointerFlat ? "flat" : "adaptive") + '"']
        .concat(s.leftHanded ? ["left-handed"] : [])
    const mouse = has("pointerSpeed", "pointerFlat", "leftHanded") ? pointer(s.pointerSpeed) : []
    const touchpad = !has("touchpadSpeed", "naturalScroll", "tapToClick", "tapDrag", "typingOff", "clickFingers", "edgeScroll", "leftHanded") ? []
        : ["accel-speed " + s.touchpadSpeed.toFixed(2)].concat(s.leftHanded ? ["left-handed"] : [], s.naturalScroll ? ["natural-scroll"] : [],
            s.tapToClick ? ["tap"] : [], s.typingOff ? ["dwt"] : [], "drag " + s.tapDrag,
            'click-method "' + (s.clickFingers ? "clickfinger" : "button-areas") + '"', 'scroll-method "' + (s.edgeScroll ? "edge" : "two-finger") + '"')
    out.push(block("input", [block("keyboard", keyboard), block("mouse", mouse), block("touchpad", touchpad),
        // niri has no way to turn it off again once a file turned it on: only this one does
        s.focusFollowsMouse ? "focus-follows-mouse" : ""].filter(l => l)))

    if (s.reduceMotion) out.push(block("animations", ["off"]))

    const layout = []
    if (has("gaps")) layout.push("gaps " + s.gaps)
    if (has("centerFocused")) layout.push("center-focused-column " + str(s.centerFocused))
    if (has("columnWidth")) layout.push(block("default-column-width", ["proportion " + s.columnWidth.toFixed(3) + ";"]))
    if (has("borderWidth", "borderColor"))
        layout.push(block("border", s.borderWidth === 0 ? ["off"]
            : ["on", "width " + s.borderWidth, "active-color " + str(s.borderColor === "accent" ? extra.accent : s.borderColor), 'inactive-color "#00000000"']))
    if (has("shadows")) layout.push(block("shadow", [s.shadows ? "on" : "off"]))
    if (s.accentColor) layout.push(block("tab-indicator", ["active-color " + str(extra.accent)]))
    out.push(block("layout", layout))

    const rule = (match, ...lines) => out.push(block("window-rule", (match ? ["match " + match] : []).concat(lines)))
    if (has("cornerRadius")) rule("", "geometry-corner-radius " + s.cornerRadius, "clip-to-geometry true")
    if (has("blur")) rule("", block("background-effect", ["blur " + s.blur]))
    if (has("activeOpacity")) rule("is-active=true", "opacity " + s.activeOpacity.toFixed(2))
    if (has("inactiveOpacity")) rule("is-active=false", "opacity " + s.inactiveOpacity.toFixed(2))
    for (const app in extra.appOpacity ?? {})
        rule("app-id=" + str("^" + app.replace(/[.*+?^${}()|[\]\\]/g, "\\$&") + "$"), "opacity " + (extra.appOpacity[app] / 100).toFixed(2))

    // niri takes the first block for a screen: one written by hand in an earlier file wins
    for (const name in extra.outputs ?? {}) {
        const o = extra.outputs[name]
        out.push(block("output " + str(name), !o.on ? ["off"] : ["mode " + str(o.mode), "scale " + o.scale, "transform " + str(o.transform),
            "position x=" + o.x + " y=" + o.y].concat(o.vrr ? ["variable-refresh-rate"] : [])))
    }

    const binds = []
    if (s.defaultTerminal !== "foot")
        binds.push("Mod+Return hotkey-overlay-title=" + str("Open a Terminal: " + s.defaultTerminal) + " { spawn " + str(s.defaultTerminal) + "; }")
    if (has("shotDelay", "shotFormat", "shotPointer", "shotCopy", "shotNotify", "screenshotDir", "screenshotName"))
        for (const [key, what] of [["Print", "region"], ["Ctrl+Print", "screen"], ["Alt+Print", "window"]])
            binds.push(key + " { spawn " + ["~/.local/bin/screenshot.sh", what, s.shotDelay, s.shotFormat === "jpeg" ? "jpeg" : "png",
                s.shotPointer, s.shotCopy, s.shotNotify, s.screenshotDir, s.screenshotName].map(str).join(" ") + "; }")
    out.push(block("binds", binds))
    return out.filter(b => b).join("\n\n") + "\n"
}

// `niri msg --json windows`, last used first
function windows(json) {
  const at = w => (w.focus_timestamp?.secs ?? 0) + (w.focus_timestamp?.nanos ?? 0) / 1e9
  return (json.trim() ? JSON.parse(json) : []).sort((a, b) => at(b) - at(a))
}

// `niri msg --json outputs` as rows the Display page edits
function outputs(json) {
    const transforms = { normal: "normal", "90": "90", "180": "180", "270": "270", flipped: "flipped", flipped90: "flipped-90", flipped180: "flipped-180", flipped270: "flipped-270" }
    return Object.values(JSON.parse(json)).sort((a, b) => a.name.localeCompare(b.name)).map(o => {
        const modes = o.modes.map(m => m.width + "x" + m.height + "@" + (m.refresh_rate / 1000).toFixed(3))
        return {
            name: o.name, label: [o.make, o.model].filter(x => x && x !== "Unknown").join(" "), modes: modes, vrrSupported: o.vrr_supported,
            on: o.logical !== null, mode: modes[o.current_mode ?? o.modes.findIndex(m => m.is_preferred)] ?? modes[0] ?? "",
            scale: o.logical?.scale ?? 1, transform: transforms[String(o.logical?.transform ?? "normal").toLowerCase().replace(/[_-]/g, "")] ?? "normal",
            x: o.logical?.x ?? 0, y: o.logical?.y ?? 0, vrr: o.vrr_enabled
        }
    })
}

// An output's size on the desktop, as neighbours see it
function logicalSize(o) {
    const [w, h] = o.mode.split("@")[0].split("x").map(n => Math.round(Number(n) / o.scale))
    return ["90", "270", "flipped-90", "flipped-270"].includes(o.transform) ? [h, w] : [w, h]
}

// `o` moved next to `other`
function place(o, other, side) {
    const [w, h] = logicalSize(o), [ow, oh] = logicalSize(other)
    return Object.assign({}, o, {
        x: side === "left" ? other.x - w : side === "right" ? other.x + ow : other.x,
        y: side === "above" ? other.y - h : side === "below" ? other.y + oh : other.y
    })
}

// The `niri msg output` calls that show `o` until niri next reads its config
function outputCommands(o) {
    if (!o.on) return [[o.name, "off"]]
    return [["on"], ["mode", o.mode], ["scale", String(o.scale)], ["transform", o.transform], ["position", "set", "--", String(o.x), String(o.y)]]
        .concat(o.vrrSupported ? [["vrr", o.vrr ? "on" : "off"]] : []).map(c => [o.name].concat(c))
}
