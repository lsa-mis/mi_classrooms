# Capybara 3.40's Chrome reset clears cookies and storage with
# Storage.clearDataForOrigin(origin: "*"). Newer Chrome (158 on the CI runner)
# rejects "*" as an invalid URL, which fails every browser spec in teardown.
#
# This swaps that one call for ones Chrome accepts: clear every cookie, then
# clear storage for the app server's own origin, the only origin specs visit.
# Delete this file once a Capybara release stops sending "*".
module CapybaraChromeResetWithoutWildcardOrigin
  def execute_cdp(cmd, **params)
    return super unless cmd == "Storage.clearDataForOrigin" && params[:origin] == "*"

    super("Network.clearBrowserCookies")
    app_origin = Capybara.current_session.server&.base_url
    super(cmd, **params, origin: app_origin) if app_origin
  end
end

Capybara::Selenium::Driver::ChromeDriver.prepend(CapybaraChromeResetWithoutWildcardOrigin)
