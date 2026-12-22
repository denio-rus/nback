require "test_helper"

class ThemeSwitcherTest < ActionDispatch::IntegrationTest
  test "head sets the theme before the stylesheet is applied" do
    get "/en/games"

    script_at = response.body.index("localStorage")
    stylesheet_at = response.body.index("<link rel=\"stylesheet\"")
    assert script_at, "inline theme script is missing"
    assert stylesheet_at
    assert_operator script_at, :<, stylesheet_at
  end

  test "inline script only accepts themes from the THEMES list" do
    get "/en/games"

    assert_includes response.body, ApplicationHelper::THEMES.to_json
    assert_includes response.body, "prefers-color-scheme"
  end

  test "the server does not set a theme" do
    get "/en/games"

    assert_select "html[data-theme]", count: 0
  end

  test "desktop and mobile switchers render one accessible icon toggle each" do
    get "/ru/games"

    assert_select "[data-controller=theme] button[type=button]", count: 2
    assert_select "[data-controller=theme] button[data-theme-light-label='Включить светлую тему']", count: 2
    assert_select "[data-controller=theme] button[data-theme-dark-label='Включить тёмную тему']", count: 2
    assert_select "[data-controller=theme] button svg[aria-hidden=true]", count: 4

    get "/en/games"
    assert_select "[data-controller=theme] button[data-theme-dark-label='Switch to dark theme']", count: 2
  end
end
