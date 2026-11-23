.pragma library

// Follows niri's focused output through `niri msg --json event-stream`. `state`
// keeps the workspace id -> output map between lines. Returns the focused output
// name, or "" when the line does not say. Only workspace lines are parsed: window
// title changes stream many times a second.
function focusedOutput(line, state) {
    if (line.startsWith('{"WorkspacesChanged"')) {
        state.outputs = {}
        let focused = ""
        for (const ws of JSON.parse(line).WorkspacesChanged.workspaces) {
            state.outputs[ws.id] = ws.output || ""
            if (ws.is_focused) focused = ws.output || ""
        }
        return focused
    }
    if (line.startsWith('{"WorkspaceActivated"')) {
        const ev = JSON.parse(line).WorkspaceActivated
        return ev.focused ? (state.outputs[ev.id] || "") : ""
    }
    return ""
}
