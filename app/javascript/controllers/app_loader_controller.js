import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["overlay", "label"]

  connect() {
    this.isBooting = false
    this.onVisit = () => {
      if (!this.isBooting) this.show("Cargando...")
    }
    this.onSubmitStart = () => {
      if (!this.isBooting) this.show("Procesando...")
    }
    this.onLoad = () => {
      if (!this.isBooting) this.hide()
    }

    document.addEventListener("turbo:visit", this.onVisit)
    document.addEventListener("turbo:submit-start", this.onSubmitStart)
    document.addEventListener("turbo:load", this.onLoad)
    document.addEventListener("turbo:submit-end", this.onLoad)

    // Pantalla de bienvenida al abrir la app por primera vez en la pestaña
    if (!sessionStorage.getItem("finanzas_ai_booted")) {
      this.isBooting = true
      this.show("Cargando FinanzasAI...")
      sessionStorage.setItem("finanzas_ai_booted", "true")
      setTimeout(() => {
        this.isBooting = false
        this.hide()
      }, 650)
    }
  }

  disconnect() {
    document.removeEventListener("turbo:visit", this.onVisit)
    document.removeEventListener("turbo:submit-start", this.onSubmitStart)
    document.removeEventListener("turbo:load", this.onLoad)
    document.removeEventListener("turbo:submit-end", this.onLoad)
  }

  showAuthLoading(event) {
    const msg = event.params?.message || "Iniciando sesión..."
    this.show(msg)
  }

  show(message = "Cargando...") {
    if (!this.hasOverlayTarget) return
    if (this.hasLabelTarget) this.labelTarget.innerText = message

    this.overlayTarget.classList.remove("hidden", "opacity-0", "pointer-events-none")
    this.overlayTarget.classList.add("opacity-100")
  }

  hide() {
    if (!this.hasOverlayTarget) return
    if (this.overlayTarget.classList.contains("hidden")) return

    this.overlayTarget.classList.remove("opacity-100")
    this.overlayTarget.classList.add("opacity-0", "pointer-events-none")

    setTimeout(() => {
      if (this.hasOverlayTarget && this.overlayTarget.classList.contains("opacity-0")) {
        this.overlayTarget.classList.add("hidden")
      }
    }, 260)
  }
}
