import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["modal", "banner", "nativeBtn", "iosPanel", "androidPanel", "iosTab", "androidTab"]

  connect() {
    this.deferredPrompt = null
    this.isStandalone = window.matchMedia("(display-mode: standalone)").matches || window.navigator.standalone === true
    this.isIOS = /iPad|iPhone|iPod/.test(navigator.userAgent) && !window.MSStream

    if (this.isStandalone) {
      return
    }

    this.onBeforeInstallPrompt = (e) => {
      e.preventDefault()
      this.deferredPrompt = e
      this.showNativeButton()
    }
    window.addEventListener("beforeinstallprompt", this.onBeforeInstallPrompt)

    this.onAppInstalled = () => {
      this.deferredPrompt = null
      this.hideBanner()
      this.closeModal()
    }
    window.addEventListener("appinstalled", this.onAppInstalled)

    // Mostrar banner discreto en móviles si no lo ha descartado
    if (this.hasBannerTarget && !localStorage.getItem("finanzas_ai_install_dismissed")) {
      const isMobile = /Android|iPhone|iPad|iPod/i.test(navigator.userAgent)
      if (isMobile) {
        this.bannerTarget.classList.remove("hidden")
      }
    }

    // Seleccionar automáticamente la pestaña según el dispositivo
    this.selectPlatform(this.isIOS ? "ios" : "android")
  }

  disconnect() {
    if (this.onBeforeInstallPrompt) {
      window.removeEventListener("beforeinstallprompt", this.onBeforeInstallPrompt)
    }
    if (this.onAppInstalled) {
      window.removeEventListener("appinstalled", this.onAppInstalled)
    }
  }

  async install() {
    if (this.deferredPrompt) {
      this.deferredPrompt.prompt()
      const { outcome } = await this.deferredPrompt.userChoice
      if (outcome === "accepted") {
        this.deferredPrompt = null
        this.hideBanner()
        this.closeModal()
      }
    } else {
      this.openModal()
    }
  }

  openModal() {
    if (this.hasModalTarget) {
      this.selectPlatform(this.isIOS ? "ios" : "android")
      this.modalTarget.classList.remove("hidden")
    }
  }

  closeModal() {
    if (this.hasModalTarget) {
      this.modalTarget.classList.add("hidden")
    }
  }

  dismissBanner() {
    localStorage.setItem("finanzas_ai_install_dismissed", "true")
    this.hideBanner()
  }

  hideBanner() {
    if (this.hasBannerTarget) {
      this.bannerTarget.classList.add("hidden")
    }
  }

  switchToIOS() {
    this.selectPlatform("ios")
  }

  switchToAndroid() {
    this.selectPlatform("android")
  }

  selectPlatform(platform) {
    const isIOS = platform === "ios"

    if (this.hasIosPanelTarget && this.hasAndroidPanelTarget) {
      this.iosPanelTarget.classList.toggle("hidden", !isIOS)
      this.androidPanelTarget.classList.toggle("hidden", isIOS)
    }

    if (this.hasIosTabTarget && this.hasAndroidTabTarget) {
      this.iosTabTarget.className = isIOS
        ? "flex-1 py-2 rounded-xl text-xs font-black bg-emerald-500 text-slate-950 transition cursor-pointer"
        : "flex-1 py-2 rounded-xl text-xs font-semibold text-theme-secondary hover:text-theme-primary transition cursor-pointer"

      this.androidTabTarget.className = !isIOS
        ? "flex-1 py-2 rounded-xl text-xs font-black bg-emerald-500 text-slate-950 transition cursor-pointer"
        : "flex-1 py-2 rounded-xl text-xs font-semibold text-theme-secondary hover:text-theme-primary transition cursor-pointer"
    }
  }

  showNativeButton() {
    this.nativeBtnTargets.forEach((btn) => btn.classList.remove("hidden"))
  }
}
