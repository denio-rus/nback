require_relative "application_system_test_case"

class PreferencesMenuTest < ApplicationSystemTestCase
  test "preferences menu closes when clicking outside" do
    page.driver.browser.manage.window.resize_to(1440, 900)
    visit games_path(locale: :en)

    menu = find("nav details", visible: true)
    menu.find("summary").click
    assert_selector "nav details[open]", visible: true

    find("nav a", text: "News", visible: true).click
    assert_no_selector "nav details[open]", visible: true
  end

  test "preferences menu closes on Escape and restores focus" do
    page.driver.browser.manage.window.resize_to(1440, 900)
    visit games_path(locale: :en)

    summary = find("nav details > summary", visible: true)
    summary.click
    assert_selector "nav details[open]", visible: true

    page.driver.browser.action.send_keys(:escape).perform
    assert_no_selector "nav details[open]", visible: true
    assert_equal summary, page.driver.browser.switch_to.active_element
  end
end
