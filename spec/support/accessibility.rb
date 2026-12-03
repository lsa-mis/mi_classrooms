require "axe-capybara"
require "axe-rspec"

# Accessibility audits for system specs.
#
# `expect_page_to_be_accessible` runs axe-core against the page Capybara is
# showing and fails on any WCAG 2.0/2.1/2.2 A or AA violation, the standard the
# LRA-1392 audit holds MClassrooms to.
#
# A violation the audit already reported, and that has an open remediation
# ticket, is listed in KNOWN_VIOLATIONS so the audit can run before every fix
# has landed. Each fix PR deletes its own entry; the audit spec then fails
# until the fix is in, which is what proves the fix works.
module AccessibilityHelpers
  WCAG_AA_TAGS = %w[wcag2a wcag2aa wcag21a wcag21aa wcag22aa].freeze

  # ticket => axe rules that ticket will fix. Skipping is per rule across every
  # audited page, so until a ticket's entry is deleted the audit is blind to
  # new violations of that rule anywhere; keep the list short-lived.
  #
  # Not here because axe cannot see them; their PRs carry their own specs:
  #   LRA-1450 card action target size (axe passes it on spacing at 1280px)
  #   LRA-1454 Trix toolbar keyboard operation
  #   LRA-1481 header reflow at 200% zoom
  KNOWN_VIOLATIONS = {
    "LRA-1448" => %w[target-size],             # footer links under 24x24px
    "LRA-1449" => %w[aria-required-parent],    # Sign Out role="menuitem"
    "LRA-1451" => %w[link-in-text-block],      # glossary link, color only
    "LRA-1452" => %w[color-contrast],          # gray-600 description text
    "LRA-1453" => %w[aria-input-field-name]    # unnamed notes trix-editor
  }.freeze

  def expect_page_to_be_accessible
    expect(page).to be_axe_clean
      .according_to(*WCAG_AA_TAGS)
      .skipping(*KNOWN_VIOLATIONS.values.flatten.uniq)
  end

  # Signs in through the non-production test login route, the same path
  # staging audits use. The session it creates is an admin session, so
  # admin-only UI (the notes editor) renders.
  def sign_in_with_test_login
    token = "system-spec-token"
    previous = ENV.to_h.slice("ENABLE_TEST_LOGIN", "TEST_LOGIN_TOKEN")
    ENV["ENABLE_TEST_LOGIN"] = "true"
    ENV["TEST_LOGIN_TOKEN"] = token

    visit test_login_path(token: token)
    expect(page).to have_content("Signed in with test login")
  ensure
    %w[ENABLE_TEST_LOGIN TEST_LOGIN_TOKEN].each { |key| ENV[key] = previous&.fetch(key, nil) }
  end
end

RSpec.configure do |config|
  config.include AccessibilityHelpers, type: :system

  config.before(:each, type: :system) do
    driven_by :selenium, using: :headless_chrome, screen_size: [1280, 900]
  end
end
