import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["card"]

  switch(event) {
    event.preventDefault()
    const url = event.currentTarget.getAttribute("href")
    if (!url) return

    if (this.hasCardTarget) {
      this.cardTarget.classList.remove("auth-card-enter")
      this.cardTarget.classList.add("auth-card-exit")
      setTimeout(() => {
        if (window.Turbo) {
          window.Turbo.visit(url)
        } else {
          window.location.href = url
        }
      }, 190)
    } else {
      window.location.href = url
    }
  }
}
