import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["selector"]
  static values = { signedIn: Boolean }

  connect() {
    if (!this.signedInValue) {
      this.applyTheme("cyber_emerald")
      return
    }

    const savedTheme = document.documentElement.dataset.theme || localStorage.getItem("finanzas_ai_theme") || "cyber_emerald"
    this.applyTheme(savedTheme)
  }

  change(event) {
    const theme = event.target.value || event.currentTarget.dataset.theme
    this.applyTheme(theme)
    localStorage.setItem("finanzas_ai_theme", theme)

    // Save to user profile in background
    fetch("/users/update_theme", {
      method: "POST",
      headers: {
        "Content-Type": "application/json",
        "X-CSRF-Token": document.querySelector('meta[name="csrf-token"]')?.content
      },
      body: JSON.stringify({ theme: theme })
    }).catch(() => {})
  }

  applyTheme(theme) {
    document.documentElement.dataset.theme = theme

    // Remove existing theme classes
    document.documentElement.classList.remove(
      "theme-cyber-emerald",
      "theme-midnight-indigo",
      "theme-sunset-gold",
      "theme-executive-light"
    )

    // Add matching class
    if (theme === "midnight_indigo") {
      document.documentElement.classList.add("theme-midnight-indigo")
    } else if (theme === "sunset_gold") {
      document.documentElement.classList.add("theme-sunset-gold")
    } else if (theme === "executive_light") {
      document.documentElement.classList.add("theme-executive-light")
    } else {
      document.documentElement.classList.add("theme-cyber-emerald")
    }

    if (this.hasSelectorTarget) {
      this.selectorTarget.value = theme
    }
  }
}
