require "rails_helper"

# The notes editor on a room page stands in for every Trix editor; the
# keyboard support is attached to all of them on trix-initialize.
RSpec.describe "Rich text toolbar from the keyboard", type: :system, js: true do
  before do
    load Rails.root.join("spec/support/test_seeds.rb")
  end

  it "is one labelled tab stop reached with Shift+Tab from the editor" do
    open_notes_editor

    find("trix-editor").send_keys([:shift, :tab])

    expect(page).to have_css("[role=toolbar][aria-label='Text formatting']")
    expect(page).to have_css("[role=toolbar] .trix-button[tabindex='0']", count: 1)
    expect(focused_button).to eq("bold")
  end

  it "moves between enabled buttons with the arrow, Home and End keys" do
    open_notes_editor
    find("trix-editor").send_keys([:shift, :tab])

    send_to_focused(:right)
    expect(focused_button).to eq("italic")

    send_to_focused(:left)
    send_to_focused(:left)
    expect(focused_button).to eq(last_enabled_button)

    send_to_focused(:home)
    expect(focused_button).to eq("bold")

    send_to_focused(:end)
    expect(focused_button).to eq(last_enabled_button)
  end

  it "formats the selection with Enter and with Space, like a click" do
    open_notes_editor
    type_and_select("Projector")

    find("trix-editor").send_keys([:shift, :tab])
    send_to_focused(:enter)

    expect(page).to have_css("trix-editor strong", text: "Projector")
    expect(page).to have_css(".trix-button[data-trix-attribute='bold'][aria-pressed='true']")

    find("trix-editor").send_keys([:shift, :tab])
    send_to_focused(:right)
    send_to_focused(:space)

    expect(page).to have_css("trix-editor em", text: "Projector")
  end

  # Screen readers can activate a button with a bare click event and no
  # key or mouse press before it (NVDA in browse mode, VoiceOver's
  # VO+Space). A doubled activation would toggle bold back off.
  it "formats the selection once from a screen reader's bare click" do
    open_notes_editor
    type_and_select("Projector")

    page.execute_script("document.querySelector(\".trix-button[data-trix-attribute='bold']\").click()")

    expect(page).to have_css("trix-editor strong", text: "Projector")
    expect(page).to have_css(".trix-button[data-trix-attribute='bold'][aria-pressed='true']")
  end

  it "formats the selection once from a mouse click" do
    open_notes_editor
    type_and_select("Projector")

    find(".trix-button[data-trix-attribute='bold']").click

    expect(page).to have_css("trix-editor strong", text: "Projector")
    expect(page).to have_css(".trix-button[data-trix-attribute='bold'][aria-pressed='true']")
  end

  it "reports formatting state through aria-pressed" do
    open_notes_editor

    expect(page).to have_css(".trix-button[data-trix-attribute='bold'][aria-pressed='false']")
    expect(page).to have_css(".trix-button[data-trix-attribute='bullet'][aria-pressed='false']")
  end

  it "adds a link through the link dialog without a mouse" do
    open_notes_editor
    type_and_select("Support site")
    find("trix-editor").send_keys([:shift, :tab])

    12.times { send_to_focused(:right) unless focused_button == "href" }
    expect(focused_button).to eq("href")
    send_to_focused(:enter)
    send_to_focused("https://example.edu/support", :enter)

    expect(page).to have_css("trix-editor a[href='https://example.edu/support']", text: "Support site")
  end

  it "keeps the editor's keyboard shortcuts" do
    open_notes_editor
    type_and_select("Lectern")

    find("trix-editor").send_keys([shortcut_modifier, "b"])

    expect(page).to have_css("trix-editor strong", text: "Lectern")
  end

  it "shows a visible focus outline on the focused button" do
    open_notes_editor

    find("trix-editor").send_keys([:shift, :tab])

    expect(focused_button).to eq("bold")
    expect(page.evaluate_script("getComputedStyle(document.activeElement).outlineStyle")).not_to eq("none")
    expect(outline_clipped_sides).to be_empty
  end

  # Trix's button row scrolls (overflow-x: auto), so it clips anything
  # drawn past its edges. The sides of the focused button's outline that
  # would fall outside the row, and so not be painted.
  def outline_clipped_sides
    page.evaluate_script(<<~JS)
      (() => {
        const button = document.activeElement
        const style = getComputedStyle(button)
        const reach = parseFloat(style.outlineOffset) + parseFloat(style.outlineWidth)
        const b = button.getBoundingClientRect()
        const row = button.closest(".trix-button-row").getBoundingClientRect()
        return [
          b.left - reach < row.left && "left", b.top - reach < row.top && "top",
          b.right + reach > row.right && "right", b.bottom + reach > row.bottom && "bottom"
        ].filter(Boolean)
      })()
    JS
  end

  def open_notes_editor
    sign_in_with_test_login
    visit room_path(1000010)
    find("trix-editor").click
  end

  def type_and_select(text)
    find("trix-editor").send_keys(text)
    expect(page).to have_css("trix-editor", text: text)
    page.execute_script("document.querySelector('trix-editor').editor.setSelectedRange([0, #{text.length}])")
  end

  def send_to_focused(*keys)
    page.driver.browser.switch_to.active_element.send_keys(*keys)
  end

  def focused_button
    page.evaluate_script(<<~JS)
      document.activeElement.dataset.trixAttribute || document.activeElement.dataset.trixAction || document.activeElement.tagName
    JS
  end

  def last_enabled_button
    page.evaluate_script(<<~JS)
      (() => {
        const buttons = [...document.querySelectorAll("trix-toolbar .trix-button-row .trix-button")]
          .filter(button => !button.disabled && button.offsetParent !== null)
        const last = buttons[buttons.length - 1]
        return last.dataset.trixAttribute || last.dataset.trixAction
      })()
    JS
  end

  # Trix binds its shortcuts to Cmd on Apple platforms and Ctrl elsewhere.
  def shortcut_modifier
    page.evaluate_script("/Mac|^iP/.test(navigator.platform)") ? :command : :control
  end
end
