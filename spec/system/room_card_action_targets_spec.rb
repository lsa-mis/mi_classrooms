require "rails_helper"

# WCAG 2.5.8 asks for pointer targets of at least 24x24 CSS px. axe passes
# these card actions on spacing alone at desktop width, so the sizes are
# measured directly, at a phone width and a desktop width.
RSpec.describe "Room card action targets", type: :system, js: true do
  before do
    load Rails.root.join("spec/support/test_seeds.rb")
    # Support only renders for a room with a support contact.
    Room.find_each { |room| create(:room_contact, rmrecnbr: room.rmrecnbr) }
  end

  [[390, 844], [1280, 900]].each do |width, height|
    it "gives each card action a 24px target that overlaps no other at #{width}px" do
      sign_in_with_test_login

      boxes = at_window_size(width, height) do
        visit rooms_path(direction: "asc")
        expect(page).to have_link("Room Details")
        card_action_boxes
      end

      expect(boxes.map { |box| box["name"] }).to match_array(ACTIONS)
      expect(boxes.reject { |box| box["width"] >= 24 && box["height"] >= 24 }).to be_empty
      expect(overlapping_pairs(boxes)).to be_empty
    end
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

  ACTIONS = ["Room Schedule", "Support", "Room Details", "Edit room"].freeze

  # The hit box of each action control in the first room card.
  def card_action_boxes
    boxes = page.evaluate_script(<<~JS)
      (() => {
        const card = document.querySelector("turbo-frame[id^='room_']")
        return [...card.querySelectorAll("a, button")]
          .filter((el) => el.offsetParent !== null)
          .map((el) => {
            const rect = el.getBoundingClientRect()
            const name = (el.querySelector("title")?.textContent || el.textContent).trim()
            return { name, left: rect.left, top: rect.top, width: rect.width, height: rect.height }
          })
      })()
    JS
    boxes.select { |box| ACTIONS.include?(box["name"]) }
  end

  def overlapping_pairs(boxes)
    boxes.combination(2).select do |a, b|
      a["left"] < b["left"] + b["width"] && b["left"] < a["left"] + a["width"] &&
        a["top"] < b["top"] + b["height"] && b["top"] < a["top"] + a["height"]
    end.map { |a, b| [a["name"], b["name"]] }
  end
end
