import { Controller } from "@hotwired/stimulus"

// The header's narrow-screen menu, following the WAI-ARIA disclosure
// pattern: one button with a stable name whose aria-expanded says whether
// the menu it controls is showing. Escape closes the menu and returns focus
// to the button; so does a click anywhere outside it.
//
// The menu is rendered open and closed here on connect, so without
// JavaScript its links are still on the page.
export default class extends Controller {
  static targets = ["button", "menu", "openIcon", "closeIcon"]

  connect() {
    this.#render(false)
  }

  toggle() {
    this.#render(!this.expanded)
  }

  closeOnEscape(event) {
    if (event.key !== "Escape" || !this.expanded) return

    this.#render(false)
    this.buttonTarget.focus()
  }

  closeOnOutsideClick(event) {
    if (this.expanded && !this.element.contains(event.target)) this.#render(false)
  }

  get expanded() {
    return this.buttonTarget.getAttribute("aria-expanded") === "true"
  }

  #render(expanded) {
    this.buttonTarget.setAttribute("aria-expanded", expanded)
    this.menuTarget.hidden = !expanded
    this.openIconTarget.classList.toggle("hidden", expanded)
    this.closeIconTarget.classList.toggle("hidden", !expanded)
  }
}
