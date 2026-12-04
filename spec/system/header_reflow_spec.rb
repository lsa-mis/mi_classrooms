require "rails_helper"

# WCAG 1.4.10 Reflow: at 200% zoom a 1280px window is a 640px viewport,
# and content must also work at 320px. The header has to fit without
# sideways scrolling and keep every navigation link reachable, through a
# disclosure menu where the full bar doesn't fit.
RSpec.describe "Header reflow", type: :system, js: true do
  NAV_LINKS = ["Find a Room", "Room Filters Glossary", "About", "Announcements",
               "API Updates", "Analytics", "AdminDoc"].freeze

  [[1024, "125% zoom on a 1280px window"], [640, "200% zoom on a 1280px window"],
   [320, "a 320px viewport"]].each do |width, label|
    it "fits the header and page heading inside #{label}" do
      sign_in_with_test_login

      overflow = at_window_size(width, 800) do
        visit about_path
        expect(page).to have_css("h1")
        elements_past_right_edge("nav, h1")
      end

      expect(overflow).to be_empty
    end

    it "reaches every navigation link through the menu at #{label}" do
      sign_in_with_test_login

      at_window_size(width, 800) do
        visit about_path
        menu_button = find_button("Main menu")
        expect(menu_button["aria-expanded"]).to eq("false")
        expect(page).to have_no_link("Room Filters Glossary")

        menu_button.click

        expect(page).to have_css("button[aria-expanded='true']", text: "Main menu")
        within("#mobile-menu") { NAV_LINKS.each { |name| expect(page).to have_link(name) } }
        expect(elements_past_right_edge("#mobile-menu")).to be_empty
        expect_page_to_be_accessible
      end
    end
  end

  it "closes the menu with Escape and returns focus to its button" do
    sign_in_with_test_login

    at_window_size(640, 800) do
      visit about_path
      find_button("Main menu").send_keys(:enter)
      expect(page).to have_css("#mobile-menu", visible: true)

      page.driver.browser.switch_to.active_element.send_keys(:escape)

      expect(page).to have_no_css("#mobile-menu", visible: true)
      expect(page.evaluate_script("document.activeElement.getAttribute('aria-controls')")).to eq("mobile-menu")
      expect(find_button("Main menu")["aria-expanded"]).to eq("false")
    end
  end

  it "shows the full navigation bar, without the menu button, on a desktop window" do
    sign_in_with_test_login

    visit about_path

    expect(page).to have_no_button("Main menu")
    expect(find("img[alt='University of Michigan Logo']").evaluate_script("this.getBoundingClientRect().width")).to be > 0
    NAV_LINKS.each do |name|
      expect(find_link(name).evaluate_script("this.getClientRects().length")).to eq(1), "#{name} wraps"
    end
    expect(elements_past_right_edge("nav")).to be_empty
  end

  private

  # Chrome won't size a window below 500px, so the viewport is emulated
  # instead. The browser outlives the example, so the override is cleared
  # for the system specs that follow.
  def at_window_size(width, height)
    page.driver.browser.execute_cdp("Emulation.setDeviceMetricsOverride",
      width: width, height: height, deviceScaleFactor: 1, mobile: false)
    yield
  ensure
    page.driver.browser.execute_cdp("Emulation.clearDeviceMetricsOverride")
  end

  # Visible elements, within the given containers, that reach past the
  # right edge of the viewport.
  def elements_past_right_edge(selector)
    page.evaluate_script(<<~JS)
      (() => {
        const edge = document.documentElement.clientWidth + 0.5
        return [...document.querySelectorAll(#{selector.to_json})]
          .flatMap((root) => [root, ...root.querySelectorAll("*")])
          .filter((el) => el.getClientRects().length && el.getBoundingClientRect().right > edge)
          .map((el) => el.tagName + "." + el.className + " right=" + Math.round(el.getBoundingClientRect().right))
      })()
    JS
  end
end
