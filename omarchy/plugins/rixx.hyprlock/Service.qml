import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons

// Bridges Omarchy's ShellIpc "lock" target (SUPER+CTRL+L, omarchy system lock,
// omarchy.idle, omarchy-sleep-lock.service, and Omarchy menu) directly to
// hyprlock. Uses zero background timers while unlocked.
Item {
  id: root

  property var shell: null
  property var publishSessionLocked: null
  property string omarchyPath: ""

  property bool lockRequested: false
  property bool sessionSecure: false
  property string lastEvent: "init"
  property string lastEventAt: ""

  readonly property bool locked: lockRequested || hyprlockProc.running || sessionSecure
  readonly property bool sessionLocked: locked

  function currentlyLocked() {
    return lockRequested || hyprlockProc.running || sessionSecure
  }

  function syncSessionLocked() {
    if (typeof publishSessionLocked === "function") {
      publishSessionLocked(currentlyLocked())
    }
  }

  onSessionLockedChanged: syncSessionLocked()
  onPublishSessionLockedChanged: syncSessionLocked()

  function logEvent(event) {
    lastEvent = event
    lastEventAt = new Date().toISOString()
    console.log("rixx.hyprlock " + lastEventAt + " " + event)
  }

  function realScreenCount() {
    var screens = Quickshell.screens || []
    var count = 0
    for (var i = 0; i < screens.length; i++) {
      var s = screens[i]
      if (s && s.name && s.width > 0 && s.height > 0) count += 1
    }
    return count
  }

  function beginLock() {
    if (hyprlockProc.running) {
      if (!sessionSecure && !securePollTimer.running) securePollTimer.start()
      return true
    }

    lockRequested = true
    sessionSecure = false
    syncSessionLocked()
    logEvent("hyprlock-requested")
    hyprlockProc.running = true
    securePollTimer.start()
    return true
  }

  Process {
    id: hyprlockProc
    command: ["sh", "-c", "pidof hyprlock >/dev/null 2>&1 && while pidof hyprlock >/dev/null 2>&1; do sleep 0.25; done || exec hyprlock"]
    onExited: function(exitCode, exitStatus) {
      securePollTimer.stop()
      root.lockRequested = false
      root.sessionSecure = false
      root.syncSessionLocked()
      root.logEvent("hyprlock-exited:" + exitCode)
      if (!wakeProc.running) wakeProc.running = true
    }
  }

  // Only runs briefly after lock() until Hyprland reports LOCK in solitaryBlockedBy
  // so omarchy-system-sleep-lock knows the session is securely locked before sleep.
  Process {
    id: sessionLockedProbe
    command: ["omarchy-hyprland-session-locked"]
    onExited: function(exitCode) {
      if (exitCode === 0 && root.currentlyLocked()) {
        root.sessionSecure = true
        securePollTimer.stop()
        root.syncSessionLocked()
        root.logEvent("hyprlock-secure")
      }
    }
  }

  Timer {
    id: securePollTimer
    interval: 150
    repeat: true
    running: false
    onTriggered: {
      if (!root.currentlyLocked() || root.sessionSecure) {
        stop()
        return
      }
      if (!sessionLockedProbe.running) sessionLockedProbe.running = true
    }
  }

  Process {
    id: wakeProc
    command: ["omarchy-system-wake"]
  }

  ShellIpc {
    target: "lock"

    function lock(): string {
      return root.beginLock() ? "ok" : "failed"
    }

    function isLocked(): string {
      return root.currentlyLocked() ? "true" : "false"
    }

    function wake(): string {
      if (!root.currentlyLocked()) return "unlocked"
      if (!wakeProc.running) wakeProc.running = true
      return "ok"
    }

    function status(): string {
      return JSON.stringify({
        backend: "hyprlock",
        locked: root.currentlyLocked(),
        requested: root.lockRequested,
        pending: root.lockRequested && !root.sessionSecure,
        sessionLocked: root.sessionSecure,
        secure: root.sessionSecure,
        realScreens: root.realScreenCount(),
        passwordPam: true,
        fingerprint: true,
        fingerprintUnavailable: false,
        authenticating: false,
        lastEvent: root.lastEvent,
        lastEventAt: root.lastEventAt
      })
    }

    function preview(): string {
      return "ok"
    }

    function hidePreview(): string {
      return "ok"
    }
  }
}
