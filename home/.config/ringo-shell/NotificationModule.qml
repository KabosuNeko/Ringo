import Quickshell
import Quickshell.Services.Notifications
import QtQuick
import "notifications.js" as Logic

Item {
  id: root

  // Entries copy what the UI shows: it outlives the Notification, which goes away once
  // untracked. A changed entry is a new object, so every binding on it notices.
  property var queue: []
  property var popups: [] // on screen, oldest first
  readonly property var current: popups[0] ?? null
  readonly property bool onIsland: !/^(top|bottom)-(left|right)$/.test(Config.s.notificationPosition)
  readonly property int slots: onIsland ? 1 : Math.max(1, Config.s.notificationCount)
  onSlotsChanged: show(popups.concat(queue))
  // the island is busy with a popup
  readonly property bool active: onIsland && current !== null
  property int displayTime: Config.s.notificationDisplayTime
  // on the island a popup hides an open overlay, so a critical one stays only while there is none
  property bool overlayOpen: false
  onOverlayOpenChanged: if (current?.critical) { start(current); armTimer() }

  // the pointer is on the island's popup: it stays, and gets its whole time again afterwards
  property bool held: false
  onHeldChanged: {
    if (!held && current) start(current)
    armTimer()
  }

  property int _idCounter: 0
  property var notifications: []
  readonly property var notificationsReversed: notifications.slice().reverse()
  property int maxStored: Config.s.maxNotificationsInStack
  property bool avoidDuplicateNotifications: Config.s.avoidDuplicateNotifications

  function fields(notif, count: int): var {
    return {
      notif: notif,
      // only the app's icon: a 16:9 attachment cropped to a tiny square is a black box
      icon: notif.appIcon.startsWith("/") ? "file://" + notif.appIcon : notif.appIcon ? Quickshell.iconPath(notif.appIcon, true) : "",
      body: notif.body,
      actions: notif.actions.filter(a => a.text),
      critical: notif.urgency === NotificationUrgency.Critical,
      baseSummary: notif.summary,
      summary: Logic.title(notif.summary, count),
      count: count
    }
  }

  function enqueue(notif): void {
    Notifier.seen(notif.appName)
    const same = avoidDuplicateNotifications ? notifications.find(e =>
      e.appName === notif.appName && e.baseSummary === notif.summary && e.body === notif.body) : undefined
    const entry = Object.assign({
      _id: same ? same._id : _idCounter++,
      appName: notif.appName,
      receivedTime: new Date()
    }, fields(notif, same ? same.count + 1 : 1))
    watch(notif, entry._id)

    notifications = notifications.filter(e => e !== same).concat([entry])
    if (same) {
      replace(entry._id, entry)
      if (same.notif) same.notif.tracked = false
    }
    trimStack()
    schedule(entry)
  }

  // An app changes a notification in place (a download's progress) or takes it back.
  function watch(notif, id: int): void {
    const changed = () => {
      changes[id] = notif
      Qt.callLater(root.applyChanges) // one update sets several properties
    }
    for (const property of ["summary", "body", "appIcon", "actions", "urgency"])
      notif[property + "Changed"].connect(changed)
    notif.closed.connect(reason => {
      if (reason === NotificationCloseReason.CloseRequested && entryOf(id)?.notif === notif) dismiss(id)
    })
  }

  property var changes: ({})
  function applyChanges(): void {
    const pending = changes
    changes = {}
    for (const id in pending) {
      const entry = entryOf(Number(id))
      if (entry && entry.notif === pending[id]) replace(entry._id, fields(pending[id], entry.count))
    }
  }

  function entryOf(id: int): var {
    return notifications.find(e => e._id === id) ?? popups.find(e => e._id === id) ?? null
  }

  function replace(id: int, fields: var): void {
    notifications = Logic.update(notifications, id, fields)
    queue = Logic.update(queue, id, fields)
    if (!popups.some(e => e._id === id)) return
    popups = Logic.update(popups, id, fields)
    start(popups.find(e => e._id === id))
    armTimer()
  }

  // when each popup goes, by id
  property var until: ({})
  function start(entry: var): void {
    until[entry._id] = entry.critical && !(onIsland && overlayOpen) ? Infinity : Date.now() + displayTime
  }
  function armTimer(): void {
    const next = Math.min(...popups.map(e => until[e._id]))
    hideTimer.stop()
    if (held || next === Infinity) return // no popup, or only critical ones
    hideTimer.interval = Math.max(1, next - Date.now())
    hideTimer.start()
  }

  // the first of these on screen, the rest waiting
  function show(entries: var): void {
    const shown = entries.slice(0, slots)
    for (const e of shown) if (!popups.includes(e)) start(e)
    queue = entries.slice(slots)
    popups = shown
    armTimer()
  }
  function advance(): void { show(popups.slice(1).concat(queue)) }

  onMaxStoredChanged: trimStack()
  function trimStack(): void {
    while (notifications.length > maxStored) {
      const old = notifications[Logic.oldest(notifications)]
      notifications = notifications.filter(e => e !== old)
      queue = queue.filter(e => e._id !== old._id) // no popup outlives its row
      if (old.notif) old.notif.tracked = false
    }
  }

  function schedule(entry): void {
    // Quiet mode holds popups back, but a critical one (battery at 5%) still shows.
    if ((Notifier.quiet || Notifier.muted.includes(entry.appName)) && !entry.critical) return
    if (popups.concat(queue).some(e => e._id === entry._id)) return // a repeat of one that is up or waiting
    if (Config.s.notificationSound) Quickshell.execDetached(["canberra-gtk-play", "-i", "message-new-instant"])
    queue = Logic.enqueue(queue, entry, maxStored)
    if (popups.length < slots) show(popups.concat(queue))
  }

  // The answer to a key, shown at once: Quiet mode does not hold it back, it waits for no other popup and leaves no
  // row in the history. What it covers comes back after it.
  function flash(summary: string, body: string): void {
    const entry = { _id: -1, summary: summary, body: body, icon: "", actions: [], critical: false, notif: null }
    show([entry].concat(popups.filter(e => e._id !== -1), queue))
  }
  function endFlash(): void { if (current?._id === -1) advance() }

  function dismiss(id: int): void {
    const entry = entryOf(id)
    if (!entry) return
    notifications = notifications.filter(e => e._id !== id)
    queue = queue.filter(e => e._id !== id)
    if (popups.some(e => e._id === id)) show(popups.filter(e => e._id !== id).concat(queue))
    if (entry.notif) entry.notif.tracked = false
  }

  function clearAll(): void {
    const all = notifications
    notifications = []
    queue = []
    show([])
    for (const entry of all) if (entry.notif) entry.notif.tracked = false
  }

  Timer {
    id: hideTimer
    onTriggered: root.show(root.popups.filter(e => root.until[e._id] > Date.now()).concat(root.queue))
  }
}
