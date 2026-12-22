require "rails_helper"

# Pages covered by the LRA-1392 accessibility audit. Known violations with an
# open ticket are skipped through AccessibilityHelpers::KNOWN_VIOLATIONS;
# anything else fails here.
#
# js: true switches DatabaseCleaner to truncation, so the seeded rows are
# committed and visible to the app server thread the browser talks to.
#
# The characteristic is shared setup because three pages render it: the
# search filters (checkbox and definition link), room details, and the
# glossary entry. Without it those parts of the pages go unaudited.
RSpec.describe "Accessibility audit", type: :system, js: true do
  before do
    load Rails.root.join("spec/support/test_seeds.rb")
    create(:room_characteristic, rmrecnbr: 1000010, chrstc_descrshort: "InstrComp",
      chrstc_descr: "Instructor Computer: Mac", chrstc_desc254: "A Mac at the lectern")
    Room.find(1000010).update!(characteristics: ["InstrComp"])
  end

  it "has no violations on the signed-out home page" do
    visit root_path

    expect_page_to_be_accessible
  end

  it "has no violations on the about page" do
    visit about_path

    expect_page_to_be_accessible
  end

  it "has no violations on the signed-in home page" do
    sign_in_with_test_login

    visit root_path

    expect_page_to_be_accessible
  end

  it "has no violations on the classroom search results" do
    sign_in_with_test_login

    visit rooms_path(direction: "asc")

    expect(page).to have_link("Room Details")
    expect(page).to have_field("Mac", type: "checkbox", visible: :all)
    expect(page).to have_css("a[aria-label='View definition for Mac']", visible: :all)
    expect_page_to_be_accessible
  end

  it "has no violations on a room details page with characteristics and the notes editor" do
    sign_in_with_test_login

    visit room_path(1000010)

    expect(page).to have_content("A Mac at the lectern")
    expect(page).to have_css("trix-editor")
    expect_page_to_be_accessible
  end

  it "has no violations on the room filters glossary" do
    sign_in_with_test_login

    visit room_filters_glossary_path

    expect(page).to have_css("h2", text: "Instructor Computer")
    expect(page).to have_content("Mac: A Mac at the lectern")
    expect_page_to_be_accessible
  end
end
