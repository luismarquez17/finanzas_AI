import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["overlay", "label"]

  connect() {
    this.hideOnTurboLoad = () => this.hide()
    document.addEventListener("turbo:load", this.hideOnTurboLoad)

    // Mostrar pantalla de carga inicial solo una vez por sesión al abrir la app
    if (!sessionStorage.getItem("finanzas_ai_booted")) {
      this.show("Cargando FinanzasAI...")
      sessionStorage.setItem("finanzas_ai_booted", "true")
      setTimeout(() => this.hide(), 650)
    }
  }

  disconnect() {
    document.removeEventListener("turbo:load", this.hideOnTurboLoad)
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
    }, 300)
  }
}
