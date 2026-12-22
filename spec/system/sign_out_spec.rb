require "rails_helper"

RSpec.describe "Signing out", type: :system, js: true do
  it "offers Sign Out as a plain button outside any menu" do
    sign_in_with_test_login

    visit root_path

    expect(page).to have_button("Sign Out")
    expect(page).to have_no_css("[role=menuitem]", visible: :all)
    expect(page).to have_no_css("[aria-haspopup]", visible: :all)
  end

  it "signs out from the keyboard" do
    sign_in_with_test_login
    visit root_path

    find_button("Sign Out").send_keys(:enter)

    expect(page).to have_button("Sign In")
    expect(page).to have_no_button("Sign Out")
  end
end
