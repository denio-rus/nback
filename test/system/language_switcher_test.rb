require_relative "application_system_test_case"

class LanguageSwitcherTest < ApplicationSystemTestCase
  test "language menu opens on desktop" do
    page.driver.browser.manage.window.resize_to(1440, 900)
    visit games_path(locale: :en)

    find("nav details > summary", visible: true).click
    toggle = find("button[data-language-menu-target='toggle']", visible: true)
    toggle.click
    assert_selector "[data-language-menu-target='menu']:not(.hidden)", visible: true
    find("body").send_keys(:escape)
    assert_no_selector "[data-language-menu-target='menu']:not(.hidden)", visible: true
  end

  test "mobile navigation closes when clicking outside" do
    page.driver.browser.manage.window.resize_to(390, 844)
    visit games_path(locale: :en)

    find("button[data-mobile-nav-target='toggle']", visible: true).click
    assert_selector "#mobile-navigation:not(.hidden)", visible: true

    page.execute_script("document.querySelector('main').dispatchEvent(new MouseEvent('click', { bubbles: true }))")
    assert_no_selector "#mobile-navigation:not(.hidden)", visible: true
  end

  test "language menu opens inside the mobile navigation" do
    page.driver.browser.manage.window.resize_to(390, 844)
    visit games_path(locale: :en)

    nav_toggle = find("button[data-mobile-nav-target='toggle']", visible: true)
    nav_toggle.click
    assert_selector "#mobile-navigation:not(.hidden)", visible: true

    language_toggle = find("#mobile-navigation button[data-language-menu-target='toggle']", visible: true)
    language_toggle.click
    assert_selector "#mobile-navigation [data-language-menu-target='menu']:not(.hidden)", visible: true
    find("body").send_keys(:escape)
    assert_no_selector "#mobile-navigation [data-language-menu-target='menu']:not(.hidden)", visible: true
  end
end
