.pragma library

// Keyboard model of the control center and Settings. With the panel itself focused, Up/Down pick a page and
// Right, Tab or Enter go into it; inside, Up/Down/Tab walk its controls (a control keeps the keys it uses,
// e.g. a slider its Left/Right) and Left or Esc come back to the pages.
// `page` is the page's Loader: going in starts after it, so the header's buttons come last. Returns whether the key was used.
function key(key, mods, panel, page, focused, step, close) {
  const inside = !panel.activeFocus
  const back = key === Qt.Key_Backtab || (key === Qt.Key_Tab && (mods & Qt.ShiftModifier))
  if (key === Qt.Key_Escape) inside ? panel.forceActiveFocus() : close()
  else if (!inside && (key === Qt.Key_Up || key === Qt.Key_Down)) step(key === Qt.Key_Up ? -1 : 1)
  else if (!inside && [Qt.Key_Right, Qt.Key_Tab, Qt.Key_Return, Qt.Key_Enter].includes(key)) walk(page, true)
  else if (inside && key === Qt.Key_Left) panel.forceActiveFocus()
  else if (inside && [Qt.Key_Up, Qt.Key_Down, Qt.Key_Tab, Qt.Key_Backtab].includes(key))
    walk(focused, key === Qt.Key_Down || (key === Qt.Key_Tab && !back))
  else return false
  return true
}

function walk(from, forward) {
  const next = from.nextItemInFocusChain(forward)
  if (next && next !== from) next.forceActiveFocus()
}
