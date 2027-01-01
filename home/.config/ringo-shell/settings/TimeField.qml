import qs

// "HH:MM" of one setting; anything else typed is not saved
Field {
  required property string key
  implicitWidth: 80
  text: Config.s[key]
  onAccepted: t => { if (/^([01]\d|2[0-3]):[0-5]\d$/.test(t.trim())) Config.set(key, t.trim()) }
}
