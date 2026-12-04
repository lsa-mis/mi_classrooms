require "rails_helper"

# WCAG 2.5.8 asks for pointer targets of at least 24x24 CSS px, and the
# footer has to reflow at 320px (1.4.10). Both are measured directly, at
# a desktop width and at 320px.
RSpec.describe "Footer link targets", type: :system, js: true do
  [[1280, 900], [320, 800]].each do |width, height|
    it "gives each footer link a 24px target that overlaps no other at #{width}px" do
      boxes = at_window_size(width, height) do
        visit about_path
        expect(page).to have_link("Privacy Notice")
        footer_link_boxes
      end

      expect(boxes.size).to eq(4)
      expect(boxes.reject { |box| box["width"] >= 24 && box["height"] >= 24 }).to be_empty
      expect(overlapping_pairs(boxes)).to be_empty
    end
  end

  it "fits the footer inside a 320px viewport without sideways scrolling" do
    overflow = at_window_size(320, 800) do
      visit about_path
      expect(page).to have_link("Privacy Notice")
      footer_overflow
    end

    expect(overflow).to be_empty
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

  # Elements of the footer that reach past the right edge of the viewport.
  def footer_overflow
    page.evaluate_script(<<~JS)
      (() => {
        const footer = document.querySelector("footer")
        const wides = [footer, ...footer.querySelectorAll("*")]
          .filter((el) => el.getBoundingClientRect().right > document.documentElement.clientWidth + 0.5)
        return wides.map((el) => el.tagName + "." + el.className)
      })()
    JS
  end

  def footer_link_boxes
    page.evaluate_script(<<~JS)
      [...document.querySelectorAll("footer a")].map((el) => {
        const rect = el.getBoundingClientRect()
        return { name: el.textContent.trim() || el.querySelector("img")?.alt,
                 left: rect.left, top: rect.top, width: rect.width, height: rect.height }
      })
    JS
  end

  def overlapping_pairs(boxes)
    boxes.combination(2).select do |a, b|
      a["left"] < b["left"] + b["width"] && b["left"] < a["left"] + a["width"] &&
        a["top"] < b["top"] + b["height"] && b["top"] < a["top"] + a["height"]
    end.map { |a, b| [a["name"], b["name"]] }
  end
end
