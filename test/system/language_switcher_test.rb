require_relative "application_system_test_case"

class LanguageSwitcherTest < ApplicationSystemTestCase
  test "language menu opens on desktop" do
    visit "/en/games"

    click_button "Change language"
    assert_link "Русский"
    find("body").send_keys(:escape)
    assert_no_link "Русский"
  end

  test "language menu opens inside the mobile navigation" do
    page.driver.browser.manage.window.resize_to(390, 844)
    visit "/en/games"

    assert_selector "button[aria-label='Open navigation menu']", visible: true
    click_button "Open navigation menu"
    click_button "Change language"
    assert_link "Русский"
    find("body").send_keys(:escape)
    assert_no_link "Русский"
  end
end
