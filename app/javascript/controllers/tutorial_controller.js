import { Controller } from "@hotwired/stimulus"

const AREA_TOURS = {
  dashboard: [
    {
      selectors: ["#kpi-salary"],
      title: "💼 Tu Sueldo / Fondo Mensual",
      description: "Aquí defines cuánto dinero tienes para el mes (tu sueldo o presupuesto base). La app irá descontando cada gasto en tiempo real."
    },
    {
      selectors: ["#kpi-available"],
      title: "💰 Dinero Disponible Real",
      description: "Tu indicador principal: te muestra exactamente cuánto dinero te queda disponible hoy para no terminar el mes en rojo."
    },
    {
      selectors: ["#kpi-allowance"],
      title: "🎯 Gasto Diario Sugerido",
      description: "Calculamos automáticamente cuánto puedes gastar por día con el saldo que te queda hasta fin de mes."
    },
    {
      selectors: ["#dashboard-converter"],
      title: "🇻🇪 Tasa del Día y Doble Moneda",
      description: "La tasa oficial se actualiza sola y todos tus montos muestran su equivalente en Bolívares y Dólares entre paréntesis."
    },
    {
      selectors: ["#ai-floating-trigger", "#desktop-ai-trigger"],
      title: "🤖 Tu Copiloto Gemini IA",
      description: "Toca aquí para hablarle, escribirle ('Gasté 15$ en almuerzo y 200 bs en taxi') o subir fotos de facturas. ¡Él registra todo por ti!"
    }
  ],
  transactions: [
    {
      selectors: ["#transactions-quick-actions"],
      title: "⚡ Registro Manual Rápido",
      description: "Desde aquí puedes anotar un nuevo Ingreso o Gasto manualmente en segundos, en USD, Bolívares u otras monedas."
    },
    {
      selectors: ["#transactions-list"],
      title: "📋 Historial Agrupado por Día",
      description: "Todos tus movimientos (manuales o dictados a Gemini) aparecen ordenados por fecha con su equivalente dual."
    }
  ],
  categories: [
    {
      selectors: ["#new-category-btn"],
      title: "➕ Crea tus Propias Categorías",
      description: "Personaliza categorías con emojis y asígnales un presupuesto mensual máximo para controlar en qué se va tu dinero."
    },
    {
      selectors: ["#categories-list"],
      title: "🏷️ Control de Presupuestos",
      description: "Cada tarjeta te muestra cuánto has gastado este mes en esa categoría y te alerta si te acercas al límite."
    }
  ],
  reports: [
    {
      selectors: ["#sheets-sync-banner"],
      title: "📊 Conexión con Google Sheets",
      description: "Conecta tu hoja de cálculo en Google Drive para que cada gasto registrado se guarde automáticamente en Excel/Sheets."
    },
    {
      selectors: ["#reports-export-actions"],
      title: "📥 Excel (.csv) e Impresión PDF",
      description: "Descarga tu reporte mensual en formato Excel (.csv) o imprímelo limpio en PDF con un solo toque."
    }
  ],
  workspaces: [
    {
      selectors: ["#theme-selector-card"],
      title: "🎨 Personaliza tu Tema",
      description: "Elige entre 4 estilos visuales (oscuros o modo claro ejecutivo) según tu gusto."
    },
    {
      selectors: ["#workspaces-list-section"],
      title: "🗂️ Espacios Separados",
      description: "Separa tus finanzas personales de las de tu pareja, hogar o negocio. Cada espacio tiene su propia moneda, sueldo y Google Sheet."
    },
    {
      selectors: ["#reset-tutorials-btn"],
      title: "🔁 Ver Guías Cuando Quieras",
      description: "Si alguna vez quieres volver a ver estos tutoriales en cada sección, solo pulsa este botón."
    }
  ]
}

export default class extends Controller {
  static targets = [
    "container",
    "overlayTop",
    "overlayBottom",
    "overlayLeft",
    "overlayRight",
    "spotlightRing",
    "tooltipCard",
    "stepNumber",
    "stepTitle",
    "stepDescription",
    "progressBar",
    "prevBtn",
    "nextBtn"
  ]

  static values = {
    shouldRun: Boolean,
    area: String
  }

  connect() {
    this.currentStep = 0
    this.steps = AREA_TOURS[this.areaValue] || []
    this.onResize = () => {
      if (!this.containerTarget.classList.contains("hidden")) {
        this.positionSpotlight()
      }
    }
    window.addEventListener("resize", this.onResize)

    if (this.shouldRunValue && this.steps.length > 0) {
      setTimeout(() => this.showStep(0), 350)
    }
  }

  disconnect() {
    window.removeEventListener("resize", this.onResize)
  }

  showStep(index) {
    if (index >= this.steps.length) {
      this.finish()
      return
    }

    this.currentStep = index
    const step = this.steps[index]

    this.stepTitleTarget.innerText = step.title
    this.stepDescriptionTarget.innerText = step.description
    this.stepNumberTarget.innerText = `Paso ${index + 1} de ${this.steps.length}`

    const pct = ((index + 1) / this.steps.length) * 100
    this.progressBarTarget.style.width = `${pct}%`

    if (this.hasPrevBtnTarget) {
      this.prevBtnTarget.classList.toggle("invisible", index === 0)
    }
    if (this.hasNextBtnTarget) {
      this.nextBtnTarget.innerText = index === this.steps.length - 1 ? "¡Entendido! ✓" : "Siguiente →"
    }

    this.containerTarget.classList.remove("hidden")
    this.activeElement = this.findVisibleElement(step.selectors)

    if (this.activeElement) {
      this.activeElement.scrollIntoView({ behavior: "smooth", block: "center" })
      setTimeout(() => this.positionSpotlight(), 220)
    } else {
      this.positionCenteredFallback()
    }
  }

  findVisibleElement(selectors = []) {
    for (const selector of selectors) {
      const el = document.querySelector(selector)
      if (el) {
        const rect = el.getBoundingClientRect()
        if (rect.width > 0 && rect.height > 0) {
          return el
        }
      }
    }
    return null
  }

  positionSpotlight() {
    if (!this.activeElement) {
      this.positionCenteredFallback()
      return
    }

    const rect = this.activeElement.getBoundingClientRect()
    const pad = 8
    const vw = window.innerWidth
    const vh = window.innerHeight

    const top = Math.max(0, rect.top - pad)
    const left = Math.max(0, rect.left - pad)
    const right = Math.min(vw, rect.right + pad)
    const bottom = Math.min(vh, rect.bottom + pad)
    const width = Math.max(0, right - left)
    const height = Math.max(0, bottom - top)

    // 4 blurred backdrop panels framing the cutout hole
    this.overlayTopTarget.style.cssText = `top:0; left:0; width:100vw; height:${top}px;`
    this.overlayBottomTarget.style.cssText = `top:${bottom}px; left:0; width:100vw; height:${Math.max(0, vh - bottom)}px;`
    this.overlayLeftTarget.style.cssText = `top:${top}px; left:0; width:${left}px; height:${height}px;`
    this.overlayRightTarget.style.cssText = `top:${top}px; left:${right}px; width:${Math.max(0, vw - right)}px; height:${height}px;`

    // Glowing spotlight ring
    this.spotlightRingTarget.classList.remove("hidden")
    this.spotlightRingTarget.style.cssText = `top:${top}px; left:${left}px; width:${width}px; height:${height}px;`

    // Position tooltip card below or above target
    const card = this.tooltipCardTarget
    card.style.position = "fixed"
    const cardWidth = Math.min(340, vw - 24)
    card.style.width = `${cardWidth}px`

    const centeredLeft = Math.min(Math.max(12, left + width / 2 - cardWidth / 2), vw - cardWidth - 12)
    card.style.left = `${centeredLeft}px`
    card.style.transform = "none"

    const spaceBelow = vh - bottom
    const spaceAbove = top
    const estimatedCardHeight = card.offsetHeight || 200

    if (spaceBelow >= estimatedCardHeight + 16 || spaceBelow >= spaceAbove) {
      card.style.top = `${Math.min(bottom + 14, vh - estimatedCardHeight - 12)}px`
      card.style.bottom = "auto"
    } else {
      card.style.top = `${Math.max(12, top - estimatedCardHeight - 14)}px`
      card.style.bottom = "auto"
    }
  }

  positionCenteredFallback() {
    this.overlayTopTarget.style.cssText = "inset:0; width:100vw; height:100vh;"
    this.overlayBottomTarget.style.cssText = "width:0; height:0;"
    this.overlayLeftTarget.style.cssText = "width:0; height:0;"
    this.overlayRightTarget.style.cssText = "width:0; height:0;"
    this.spotlightRingTarget.classList.add("hidden")

    const card = this.tooltipCardTarget
    card.style.position = "fixed"
    card.style.width = `${Math.min(360, window.innerWidth - 32)}px`
    card.style.top = "50%"
    card.style.left = "50%"
    card.style.transform = "translate(-50%, -50%)"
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
    this.containerTarget.classList.add("hidden")

    fetch("/users/complete_onboarding", {
      method: "POST",
      headers: {
        "Content-Type": "application/json",
        "X-CSRF-Token": document.querySelector('meta[name="csrf-token"]')?.content
      },
      body: JSON.stringify({ area: this.areaValue })
    }).catch(() => {})
  }
}
