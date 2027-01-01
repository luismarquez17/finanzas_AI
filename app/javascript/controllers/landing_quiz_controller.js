import { Controller } from "@hotwired/stimulus"

const GOAL_LABELS = {
  salary: {
    title: "Control de Sueldo y Quincenas",
    summary: "Activaremos tu tablero de Disponible en Mano HOY, Gasto Diario Sugerido y tus fechas de cobro para que nunca te quedes en cero antes del 15 o 30."
  },
  debts: {
    title: "Plan Inteligente de Compromisos",
    summary: "Te mostraremos el orden matemático óptimo (Avalancha + Bola de Nieve) para saber qué pagar hoy y qué esperar hasta tu próximo cobro sin estrés."
  },
  business: {
    title: "Espacio Separado para tu Negocio",
    summary: "Crearemos tu espacio 'Mi Negocio' separado de tus gastos personales, con lectura IA de facturas/recibos y reportes listos para imprimir."
  },
  sheets: {
    title: "App + Google Sheets / Excel Automático",
    summary: "Anota por voz, texto o foto en 3 segundos y descarga tu reporte en Excel (.csv), PDF o sincronízalo automáticamente con Google Sheets."
  }
}

export default class extends Controller {
  static targets = ["step1", "step2", "step3", "result", "progress", "stepLabel", "resultTitle", "resultSummary", "resultBadges"]

  connect() {
    this.prefs = {
      goal: "salary",
      income_type: "installments",
      base_currency: "USD"
    }
    this.showStep(1)
  }

  selectGoal(event) {
    this.prefs.goal = event.currentTarget.dataset.value
    this.showStep(2)
  }

  selectIncome(event) {
    this.prefs.income_type = event.currentTarget.dataset.value
    this.showStep(3)
  }

  async selectCurrency(event) {
    this.prefs.base_currency = event.currentTarget.dataset.value
    await this.savePreferences()
    this.renderResult()
    this.showStep(4)
  }

  restart() {
    this.showStep(1)
  }

  showStep(num) {
    const panels = [this.step1Target, this.step2Target, this.step3Target, this.resultTarget]
    panels.forEach((el, idx) => {
      el.classList.toggle("hidden", idx + 1 !== num)
    })

    const pct = num === 4 ? 100 : (num / 3) * 100
    if (this.hasProgressTarget) {
      this.progressTarget.style.width = `${pct}%`
    }
    if (this.hasStepLabelTarget) {
      this.stepLabelTarget.innerText = num === 4 ? "¡Listo! Tu configuración personalizada" : `Pregunta ${num} de 3`
    }
  }

  renderResult() {
    const goalInfo = GOAL_LABELS[this.prefs.goal] || GOAL_LABELS.salary
    if (this.hasResultTitleTarget) this.resultTitleTarget.innerText = goalInfo.title
    if (this.hasResultSummaryTarget) this.resultSummaryTarget.innerText = goalInfo.summary

    if (this.hasResultBadgesTarget) {
      const incomeMap = {
        single: "Pago mensual único",
        installments: "Cobros divididos por fechas",
        variable: "Ingresos variables"
      }
      const badges = [
        `Moneda base: ${this.prefs.base_currency}`,
        incomeMap[this.prefs.income_type] || "Cobros divididos",
        "15 días gratis incluidos"
      ]
      this.resultBadgesTarget.innerHTML = badges
        .map((b) => `<span class="px-2.5 py-1 rounded-full bg-emerald-500/15 border border-emerald-500/30 text-emerald-300 text-[11px] font-bold">${b}</span>`)
        .join("")
    }
  }

  async savePreferences() {
    try {
      await fetch("/onboarding_preferences", {
        method: "POST",
        headers: {
          "Content-Type": "application/json",
          "Accept": "application/json",
          "X-CSRF-Token": document.querySelector('meta[name="csrf-token"]')?.content
        },
        body: JSON.stringify(this.prefs)
      })
    } catch (_) {}
  }
}
