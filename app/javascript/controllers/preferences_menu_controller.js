import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  closeOnOutside(event) {
    if (!this.element.contains(event.target)) this.close()
  }

  closeOnEscape(event) {
    if (event.key !== "Escape" || !this.element.open) return

    this.close()
    this.element.querySelector("summary")?.focus()
  }

  close() {
    this.element.open = false
  }
}
