import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["option"]

  connect() {
    this.markCurrent()
    this.handlePaletteChange = this.markCurrent.bind(this)
    document.addEventListener("palette:changed", this.handlePaletteChange)
  }

  disconnect() {
    document.removeEventListener("palette:changed", this.handlePaletteChange)
  }

  choose(event) {
    const palette = event.currentTarget.dataset.paletteValue
    if (!this.optionTargets.some((option) => option.dataset.paletteValue === palette)) return

    document.documentElement.dataset.palette = palette
    try { localStorage.setItem("palette", palette) } catch (_error) { /* storage may be blocked */ }
    document.dispatchEvent(new Event("palette:changed"))
  }

  markCurrent() {
    const current = document.documentElement.dataset.palette
    this.optionTargets.forEach((option) => {
      option.setAttribute("aria-pressed", String(option.dataset.paletteValue === current))
    })
  }
}
