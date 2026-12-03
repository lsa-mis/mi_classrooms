// Makes every Trix toolbar usable from the keyboard, following the WAI-ARIA
// toolbar pattern: the button row is one tab stop, arrow keys and Home/End
// move between buttons, and Enter or Space activates the focused button.
//
// Trix needs help on two counts. Its toolbar template gives every button
// tabindex="-1", so Tab never reaches them. And it acts on mousedown, while
// cancelling click, so a keyboard press on a focused button does nothing.
// Enter and Space are therefore replayed as the mousedown Trix listens for.
// After a formatting button acts, Trix returns focus to the editor with the
// selection intact, so the keyboard path matches the mouse one.

const BUTTONS = ".trix-button-row .trix-button"
const TOGGLES = "[data-trix-attribute]:not([data-trix-attribute='href'])"
const prepared = new WeakSet()

// Buttons a keyboard user can land on: hidden groups (file tools) and
// disabled buttons (undo with nothing to undo) are skipped.
function usableButtons(toolbar) {
  return [...toolbar.querySelectorAll(BUTTONS)]
    .filter((button) => !button.disabled && button.offsetParent !== null)
}

function makeTabStop(toolbar, target) {
  toolbar.querySelectorAll(BUTTONS).forEach((button) => {
    button.tabIndex = button === target ? 0 : -1
  })
}

// Keeps exactly one usable tab stop, and pressed state in step with the
// trix-active class Trix toggles as the selection's formatting changes.
function sync(toolbar) {
  const buttons = usableButtons(toolbar)
  const current = buttons.find((button) => button.tabIndex === 0)
  makeTabStop(toolbar, current || buttons[0])

  toolbar.querySelectorAll(TOGGLES).forEach((button) => {
    button.setAttribute("aria-pressed", button.classList.contains("trix-active"))
  })
}

function targetFor(key, buttons, index) {
  const last = buttons.length - 1
  switch (key) {
    case "ArrowRight": return buttons[index >= last ? 0 : index + 1]
    case "ArrowLeft": return buttons[index <= 0 ? last : index - 1]
    case "Home": return buttons[0]
    case "End": return buttons[last]
  }
}

function handleKeydown(toolbar, event) {
  const button = event.target.closest(BUTTONS)
  if (!button) return

  if (event.key === "Enter" || event.key === " ") {
    event.preventDefault()
    makeTabStop(toolbar, button)
    button.dispatchEvent(new MouseEvent("mousedown", { bubbles: true, cancelable: true }))
    return
  }

  const buttons = usableButtons(toolbar)
  const target = targetFor(event.key, buttons, buttons.indexOf(button))
  if (!target) return

  event.preventDefault()
  makeTabStop(toolbar, target)
  target.focus()
}

function prepare(editor) {
  const toolbar = editor.toolbarElement
  const row = toolbar?.querySelector(".trix-button-row")
  if (!row || prepared.has(toolbar)) return
  prepared.add(toolbar)

  row.setAttribute("role", "toolbar")
  row.setAttribute("aria-label", "Text formatting")
  if (editor.id) row.setAttribute("aria-controls", editor.id)
  toolbar.querySelector("[data-trix-attribute='href']")?.setAttribute("aria-haspopup", "dialog")

  row.addEventListener("keydown", (event) => handleKeydown(toolbar, event))
  new MutationObserver(() => sync(toolbar))
    .observe(row, { subtree: true, attributes: true, attributeFilter: ["class", "disabled"] })
  sync(toolbar)
}

document.addEventListener("trix-initialize", (event) => prepare(event.target))
