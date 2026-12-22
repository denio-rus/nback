import { Controller } from "@hotwired/stimulus"

// Switches the color theme. The choice is kept in localStorage, never on the
// server. The initial theme is set by the inline script in the layout head.
export default class extends Controller {
  static targets = ["button", "lightIcon", "darkIcon"]
  static values = { themes: Array }

  connect() {
    this.handleThemeChange = this.markCurrent.bind(this)
    document.addEventListener("theme:changed", this.handleThemeChange)
    this.markCurrent()
  }

  disconnect() {
    document.removeEventListener("theme:changed", this.handleThemeChange)
  }

  choose() {
    const current = document.documentElement.dataset.theme
    const next = current === "dark" ? "light" : "dark"

    if (!this.themesValue.includes(next)) return

    document.documentElement.dataset.theme = next
    try { localStorage.setItem("theme", next) } catch (_error) { /* storage may be blocked */ }
    document.dispatchEvent(new Event("theme:changed"))
  }

  markCurrent() {
    const isDark = document.documentElement.dataset.theme === "dark"
    const label = isDark ? this.buttonTarget.dataset.themeLightLabel : this.buttonTarget.dataset.themeDarkLabel

    this.buttonTarget.setAttribute("aria-label", label)
    this.buttonTarget.setAttribute("title", label)
    this.lightIconTarget.classList.toggle("hidden", !isDark)
    this.darkIconTarget.classList.toggle("hidden", isDark)
  }
}
