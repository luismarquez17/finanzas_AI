import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["modal", "step", "stepTitle", "stepDescription", "stepNumber", "progressBar"]
  static values = {
    shouldRun: Boolean
  }

  connect() {
    this.currentStep = 0
    this.steps = [
      {
        title: "⚡ La Filosofía: Tu Sueldo Manda",
        description: "En FinanzasAI no te complicamos con contabilidad aburrida. Defines tu Sueldo Mensual Base y la app descuenta automáticamente cada gasto para que siempre sepas cuánto te queda realmente.",
        badge: "Paso 1 de 4",
        highlightId: "kpi-salary"
      },
      {
        title: "🎯 Disponible Real y Margen Diario",
        description: "Tu métrica más poderosa: calcula exactamente cuánto dinero puedes gastar por día para llegar a fin de mes en positivo y sin estrés financiero.",
        badge: "Paso 2 de 4",
        highlightId: "kpi-allowance"
      },
      {
        title: "🇻🇪 Tasa del Día y Doble Moneda",
        description: "Se actualiza automáticamente con la tasa oficial. Cada monto muestra a su lado entre paréntesis el equivalente en Bolívares o Dólares en tiempo real.",
        badge: "Paso 3 de 4",
        highlightId: "currency-ticker"
      },
      {
        title: "🤖 Copiloto Gemini & Hojas de Cálculo",
        description: "Chatea con Gemini, mándale notas de voz o fotos de facturas. Además, tus datos se sincronizan con Hojas de Cálculo listas para imprimir cuando quieras.",
        badge: "Paso 4 de 4",
        highlightId: "ai-floating-trigger"
      }
    ]

    const dismissedLocal = localStorage.getItem("finanzas_ai_onboarded") === "true"
    if (this.shouldRunValue && !dismissedLocal) {
      setTimeout(() => this.showStep(0), 400)
    }
  }

  showStep(index) {
    if (index >= this.steps.length) {
      this.finish()
      return
    }

    this.currentStep = index
    const s = this.steps[index]
    this.stepTitleTarget.innerText = s.title
    this.stepDescriptionTarget.innerText = s.description
    this.stepNumberTarget.innerText = s.badge

    const progressPercent = ((index + 1) / this.steps.length) * 100
    if (this.hasProgressBarTarget) {
      this.progressBarTarget.style.width = `${progressPercent}%`
    }

    this.modalTarget.classList.remove("hidden")
  }

  next() {
    this.showStep(this.currentStep + 1)
  }

  previous() {
    if (this.currentStep > 0) {
      this.showStep(this.currentStep - 1)
    }
  }

  finish() {
    this.modalTarget.classList.add("hidden")
    localStorage.setItem("finanzas_ai_onboarded", "true")

    fetch("/users/complete_onboarding", {
      method: "POST",
      headers: {
        "Content-Type": "application/json",
        "X-CSRF-Token": document.querySelector('meta[name="csrf-token"]')?.content
      }
    }).catch(() => {})
  }
}
