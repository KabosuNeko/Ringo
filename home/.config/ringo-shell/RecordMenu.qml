import Quickshell

MenuStrip {
  property string output: "" // the screen to record

  items: [
    { icon: "󰕾", label: "System", action: () => record("only-sound") },
    { icon: "󰍬", label: "Mic", action: () => record("micro") },
    { icon: "󰝟", label: "No Sound", action: () => record("no-sound") }
  ]

  function record(mode: string): void {
    const s = Config.s
    Quickshell.execDetached({
      command: [Quickshell.env("HOME") + "/.local/bin/record.sh", mode],
      environment: {
        RINGO_RECORD_DIR: WallpaperController.expand(s.recordDir), RINGO_RECORD_NAME: s.recordName, RINGO_RECORD_FPS: String(s.recordFps),
        RINGO_RECORD_QUALITY: s.recordQuality, RINGO_RECORD_CURSOR: String(s.recordCursor), RINGO_RECORD_REGION: String(s.recordRegion),
        RINGO_RECORD_OUTPUT: output
      }
    })
  }
}
