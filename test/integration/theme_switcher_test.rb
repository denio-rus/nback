require "test_helper"

class ThemeSwitcherTest < ActionDispatch::IntegrationTest
  test "head sets appearance preferences before the stylesheet is applied" do
    get "/en/games"

    script_at = response.body.index("localStorage")
    stylesheet_at = response.body.index(%q(<link rel="stylesheet"))
    assert script_at, "inline appearance script is missing"
    assert stylesheet_at
    assert_operator script_at, :<, stylesheet_at
  end

  test "inline script only accepts known themes and palettes" do
    get "/en/games"

    assert_includes response.body, ApplicationHelper::THEMES.to_json
    assert_includes response.body, ApplicationHelper::PALETTES.to_json
    assert_includes response.body, "ocean-pastel"
    assert_includes response.body, "prefers-color-scheme"
    assert_includes response.body, "clickRipples"
  end

  test "the server does not set appearance preferences" do
    get "/en/games"

    assert_select "html[data-theme]", count: 0
    assert_select "html[data-palette]", count: 0
  end

  test "desktop and mobile switchers render accessible theme and palette controls" do
    get "/ru/games"

    assert_select "[data-controller=theme] button[type=button]", count: 2
    assert_select "#click_ripples_desktop[data-click-ripple-target=toggle][type=checkbox]", count: 1
    assert_select "#click_ripples_mobile[data-click-ripple-target=toggle][type=checkbox]", count: 1
    assert_select "[data-controller=click-ripple] input[type=checkbox][data-click-ripple-target=toggle]", count: 2
    assert_select "[data-controller=theme] button[data-theme-light-label='Включить светлую тему']", count: 2
    assert_select "[data-controller=theme] button[data-theme-dark-label='Включить тёмную тему']", count: 2
    assert_select "[data-controller=theme] button svg[aria-hidden=true]", count: 4
    assert_select "[data-controller=palette] button[data-palette-value]", count: ApplicationHelper::PALETTES.size * 2
    assert_select "[data-controller=palette] button[aria-pressed='false']", count: ApplicationHelper::PALETTES.size * 2

    get "/en/games"
    assert_select "[data-controller=theme] button[data-theme-dark-label='Switch to dark theme']", count: 2
    assert_select "[data-controller=palette] button[data-palette-value='pink-pastel']", count: 2
  end
end
