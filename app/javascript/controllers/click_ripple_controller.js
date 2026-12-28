import { Controller } from "@hotwired/stimulus"

// Adds an optional water-like ripple at the point of each click.
export default class extends Controller {
  static targets = ["toggle"]

  connect() {
    this.enabled = document.documentElement.dataset.clickRipples === "true"
    this.syncToggles()
    this.handleClick = this.showRipple.bind(this)
    document.addEventListener("click", this.handleClick, true)
  }

  disconnect() {
    document.removeEventListener("click", this.handleClick, true)
  }

  toggle(event) {
    this.enabled = event.currentTarget.checked
    document.documentElement.dataset.clickRipples = String(this.enabled)
    try {
      localStorage.setItem("clickRipples", String(this.enabled))
    } catch (_error) {
      // The preference remains active for the current page if storage is blocked.
    }
    this.syncToggles()
  }

  syncToggles() {
    this.toggleTargets.forEach((toggle) => { toggle.checked = this.enabled })
  }

  showRipple(event) {
    if (!this.enabled || event.defaultPrevented || event.button > 0) return
    if (window.matchMedia("(prefers-reduced-motion: reduce)").matches) return

    const target = event.target instanceof Element ? event.target : null
    if (!target || target.closest("[data-no-click-ripple], .click-ripple")) return

    const rect = target.getBoundingClientRect()
    const x = Number.isFinite(event.clientX) && event.clientX !== 0 ? event.clientX : rect.left + rect.width / 2
    const y = Number.isFinite(event.clientY) && event.clientY !== 0 ? event.clientY : rect.top + rect.height / 2
    const ripple = document.createElement("span")
    ripple.className = "click-ripple"
    ripple.style.left = `${x}px`
    ripple.style.top = `${y}px`
    document.body.appendChild(ripple)
    ripple.addEventListener("animationend", () => ripple.remove(), { once: true })
    window.setTimeout(() => ripple.remove(), 900)
  }
}
