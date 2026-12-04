require "rails_helper"

RSpec.describe "Note editor label", type: :system, js: true do
  before do
    load Rails.root.join("spec/support/test_seeds.rb")
  end

  it "names the new-note editor with its visible label" do
    sign_in_with_test_login

    visit room_path(1000010)

    expect(editor_names).to eq(["Note"])
  end

  it "gives each editor its own name when a note is edited in place" do
    note = create(:note, noteable: Room.find(1000010), body: "Projector bulb is dim")
    sign_in_with_test_login
    visit room_path(1000010)

    within("turbo-frame##{ActionView::RecordIdentifier.dom_id(note)}") { click_link "Edit" }

    expect(page).to have_css("trix-editor", count: 2)
    expect(editor_names).to eq(["Note", "Note"])
    expect(page.all("trix-editor").map { |editor| editor[:id] }.uniq.size).to eq(2)
    expect_page_to_be_accessible
  end

  it "keeps the editor named after a note is saved" do
    sign_in_with_test_login
    visit room_path(1000010)

    find("trix-editor").click.send_keys("Whiteboard markers missing")
    click_button "Create Note"

    # Test-mode Action Cable doesn't broadcast the saved note to the page,
    # so the typed text only ever appears in the editor. Its going away is
    # the sign the form was replaced with a fresh one.
    expect(page).to have_no_css("trix-editor", text: "Whiteboard markers missing")
    expect(page).to have_css("trix-editor")
    expect(Note.last.body.to_plain_text).to eq("Whiteboard markers missing")
    expect(editor_names).to eq(["Note"])
  end

  # The text each trix-editor's aria-labelledby points at: the editor's
  # accessible name, resolved the way assistive technology resolves it.
  def editor_names
    page.all("trix-editor").map do |editor|
      label_id = editor[:"aria-labelledby"]
      label_id.present? ? find(:css, "##{label_id}", visible: :all).text : nil
    end
  end
end
