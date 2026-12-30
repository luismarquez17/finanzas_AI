import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["panel", "statusBadge", "enableBtn", "soundToggleText", "badge"]
  static values = {
    enabled: Boolean,
    alerts: Array
  }

  connect() {
    const localEnabled = localStorage.getItem("finanzas_ai_notifications")
    if (localEnabled === "true") {
      this.enabledValue = true
    }

    this.updateUI()

    if (this.enabledValue && this.alertsValue.length > 0) {
      this.notifyNewAlerts()
    }
  }

  togglePanel() {
    if (this.hasPanelTarget) {
      this.panelTarget.classList.toggle("hidden")
      this.markAllAsRead()
    }
  }

  getReadAlertIds() {
    try {
      return JSON.parse(localStorage.getItem("finanzas_ai_read_alerts") || "[]")
    } catch (_) {
      return []
    }
  }

  markAllAsRead() {
    const currentIds = this.alertsValue.map((a) => a.id)
    if (currentIds.length === 0) return

    const merged = [...new Set([...this.getReadAlertIds(), ...currentIds])].slice(-100)
    localStorage.setItem("finanzas_ai_read_alerts", JSON.stringify(merged))
    this.updateBadgeCount()
  }

  updateBadgeCount() {
    const readIds = this.getReadAlertIds()
    const unreadCount = this.alertsValue.filter((a) => !readIds.includes(a.id)).length

    this.badgeTargets.forEach((badge) => {
      if (unreadCount > 0) {
        badge.textContent = unreadCount
        badge.classList.remove("hidden")
      } else {
        badge.classList.add("hidden")
      }
    })
  }

  async enablePermanently() {
    this.enabledValue = true
    localStorage.setItem("finanzas_ai_notifications", "true")
    this.updateUI()
    this.playChime()

    if ("Notification" in window && Notification.permission === "default") {
      try {
        await Notification.requestPermission()
      } catch (_) {}
    }

    await this.persistEnabledState(true)

    if (this.alertsValue.length > 0) {
      this.sendBrowserNotifications(this.alertsValue.slice(0, 2))
    }
  }

  async toggleMute() {
    const nextState = !this.enabledValue
    this.enabledValue = nextState
    localStorage.setItem("finanzas_ai_notifications", nextState ? "true" : "false")
    this.updateUI()

    if (nextState) {
      this.playChime()
      if ("Notification" in window && Notification.permission === "default") {
        try {
          await Notification.requestPermission()
        } catch (_) {}
      }
    }

    await this.persistEnabledState(nextState)
  }

  testSound() {
    this.playChime()
  }

  async persistEnabledState(enabled) {
    try {
      await fetch("/users/toggle_notifications", {
        method: "POST",
        headers: {
          "Content-Type": "application/json",
          "Accept": "application/json",
          "X-CSRF-Token": document.querySelector('meta[name="csrf-token"]')?.content
        },
        body: JSON.stringify({ enabled: enabled })
      })
    } catch (_) {}
  }

  notifyNewAlerts() {
    const todayKey = `finanzas_ai_notified_${new Date().toISOString().slice(0, 10)}`
    let seenIds = []
    try {
      seenIds = JSON.parse(localStorage.getItem(todayKey) || "[]")
    } catch (_) {
      seenIds = []
    }

    const unseen = this.alertsValue.filter((a) => !seenIds.includes(a.id))
    if (unseen.length === 0) return

    // Reproducir sonido suave al detectar recordatorios nuevos del día
    this.playChime()
    this.sendBrowserNotifications(unseen.slice(0, 2))

    const updatedSeen = [...new Set([...seenIds, ...unseen.map((a) => a.id)])]
    localStorage.setItem(todayKey, JSON.stringify(updatedSeen))
  }

  sendBrowserNotifications(items) {
    if (!("Notification" in window) || Notification.permission !== "granted") return

    items.forEach((item) => {
      try {
        const n = new Notification(`${item.icon} ${item.title}`, {
          body: item.body,
          icon: "/icon.png"
        })
        n.onclick = () => {
          window.focus()
          if (item.url) window.location.href = item.url
        }
      } catch (_) {}
    })
  }

  // Sonido cristalino sintetizado con Web Audio API (cero archivos externos)
  playChime() {
    try {
      const AudioCtx = window.AudioContext || window.webkitAudioContext
      if (!AudioCtx) return

      const ctx = new AudioCtx()
      const now = ctx.currentTime

      // Nota 1: Mi5 (659.25 Hz)
      this.playTone(ctx, 659.25, now, 0.14, 0.12)
      // Nota 2: La5 (880 Hz)
      this.playTone(ctx, 880.0, now + 0.12, 0.28, 0.14)
    } catch (_) {}
  }

  playTone(ctx, freq, startTime, duration, volume) {
    const osc = ctx.createOscillator()
    const gain = ctx.createGain()

    osc.type = "sine"
    osc.frequency.setValueAtTime(freq, startTime)

    gain.gain.setValueAtTime(0.001, startTime)
    gain.gain.exponentialRampToValueAtTime(volume, startTime + 0.02)
    gain.gain.exponentialRampToValueAtTime(0.001, startTime + duration)

    osc.connect(gain)
    gain.connect(ctx.destination)

    osc.start(startTime)
    osc.stop(startTime + duration + 0.02)
  }

  updateUI() {
    if (this.hasStatusBadgeTarget) {
      if (this.enabledValue) {
        this.statusBadgeTarget.innerText = "🔔 Sonido Activo"
        this.statusBadgeTarget.className = "text-[10px] font-bold px-2 py-0.5 rounded-full bg-emerald-500/20 text-emerald-400"
      } else {
        this.statusBadgeTarget.innerText = "🔕 Silenciado"
        this.statusBadgeTarget.className = "text-[10px] font-bold px-2 py-0.5 rounded-full bg-slate-800 text-slate-400"
      }
    }

    if (this.hasEnableBtnTarget) {
      this.enableBtnTarget.classList.toggle("hidden", this.enabledValue)
    }

    if (this.hasSoundToggleTextTarget) {
      this.soundToggleTextTarget.innerText = this.enabledValue ? "Silenciar" : "Activar"
    }

    this.updateBadgeCount()
  }
}
