require "test_helper"
require "capybara/selenium/driver_specializations/chrome_driver"

# TODO: Remove this workaround when Capybara includes the Chrome 158 reset fix.
# Tracked in https://github.com/denio-rus/nback/issues/13
module Chrome158StorageReset
  def reset!
    return super unless @browser

    @reset_origin = Addressable::URI.parse(current_url)&.origin
    @reset_origin = nil unless @reset_origin&.start_with?("http")

    super
  ensure
    @reset_origin = nil
  end

  private

  def execute_cdp(command, params = {})
    return super unless command == "Storage.clearDataForOrigin" && params[:origin] == "*"

    super
  rescue Selenium::WebDriver::Error::InvalidArgumentError
    # Chrome 158+ rejects the wildcard origin. Clear cookies and this app's storage instead.
    super("Network.clearBrowserCookies")
    return unless @reset_origin && params[:storageTypes].to_s.split(",").include?("local_storage")

    super("Storage.clearDataForOrigin", origin: @reset_origin, storageTypes: "local_storage")
  end
end

Capybara::Selenium::Driver::ChromeDriver.prepend(Chrome158StorageReset)

class ApplicationSystemTestCase < ActionDispatch::SystemTestCase
  driven_by :selenium, using: :headless_chrome
end
