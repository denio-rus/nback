require_relative "application_system_test_case"

class PreferencesMenuTest < ApplicationSystemTestCase
  test "preferences menu closes when clicking outside" do
    page.driver.browser.manage.window.resize_to(1440, 900)
    visit games_path(locale: :en)

    find("nav details > summary", visible: true).click
    assert_selector "nav details[open]", visible: true

    find("nav").click(x: 5, y: 8)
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
    assert_equal summary.native, page.driver.browser.switch_to.active_element
  end

  test "selected palette is applied and persists across page navigation" do
    page.driver.browser.manage.window.resize_to(1440, 900)
    visit games_path(locale: :en)

    find("nav details > summary", visible: true).click
    find("nav details[data-palette-menu] > summary", visible: true).click

    palette_choices = find("nav details[data-palette-menu] [data-controller='palette']")
    assert_equal 10, palette_choices.all("button[data-palette-value]").size
    assert_equal "Ocean · Pastel", palette_choices.find("button[data-palette-value='ocean-pastel']")["aria-label"]
    assert_no_selector "nav details[data-palette-menu] button span.truncate", visible: true

    find("nav [data-palette-value='pink-vivid']", visible: true).click

    assert_selector "html[data-palette='pink-vivid']"
    assert_equal "pink-vivid", page.evaluate_script("localStorage.getItem('palette')")

    visit about_path(locale: :en)
    assert_selector "html[data-palette='pink-vivid']"
  end

  test "mobile palette choices are hidden until the palette menu opens" do
    page.driver.browser.manage.window.resize_to(390, 844)
    visit games_path(locale: :en)

    find("button[data-mobile-nav-target='toggle']", visible: true).click
    assert_selector "#mobile-navigation:not(.hidden)", visible: true

    palette_menu = find("#mobile-navigation details[data-palette-menu] > summary", visible: true)
    assert_no_selector "#mobile-navigation details[data-palette-menu] [data-palette-value]", visible: true
    assert_no_selector "nav details[data-palette-menu] [data-palette-value]", visible: true

    palette_menu.click
    assert_selector "#mobile-navigation details[data-palette-menu] [data-palette-value=\"pink-vivid\"]", visible: true

    find("#mobile-navigation details[data-palette-menu] [data-palette-value=\"pink-vivid\"]", visible: true).click
    assert_selector "html[data-palette=\"pink-vivid\"]"
  end
end
