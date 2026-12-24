require "test_helper"

class LocaleRoutingTest < ActionDispatch::IntegrationTest
  def root_with(language)
    get "/", headers: { "Accept-Language" => language }
  end

  test "root redirects to the language from Accept-Language" do
    root_with "ru-RU,ru;q=0.9,en;q=0.8"
    assert_redirected_to "/ru/games"
  end

  test "root picks the first supported language in the header" do
    root_with "nl,id;q=0.9,pl;q=0.8,fr-FR;q=0.7,pt-BR;q=0.5,ru;q=0.4"
    assert_redirected_to "/id/games"
  end

  test "root falls back to the default language for unknown languages" do
    root_with "ro-RO,nl;q=0.8"
    assert_redirected_to "/en/games"
  end

  test "root falls back to the default language without a header" do
    get "/"
    assert_redirected_to "/en/games"
  end

  test "root ignores garbage and oversized headers" do
    [ "'; DROP TABLE users;--", ";;,,", "x" * 10_000, "../../etc/passwd" ].each do |header|
      root_with header
      assert_redirected_to "/en/games", header.first(20)
    end
  end

  test "root response varies by Accept-Language" do
    get "/"
    assert_includes response.headers["Vary"].to_s, "Accept-Language"
  end

  test "a language prefix alone redirects to the games list" do
    get "/ru"
    assert_redirected_to "/ru/games"
  end

  test "an unknown language prefix returns 404" do
    get "/xx/games"
    assert_response :not_found
  end

  test "a path without a language prefix returns 404" do
    get "/games"
    assert_response :not_found
  end

  test "links keep the language of the request" do
    get "/ru/games"
    assert_response :success
    assert_select "nav a[href=?]", "/ru/games", minimum: 1
    assert_select "nav a[href^=?]", "/en/", count: 2 # desktop and mobile language switchers
  end

  test "health check works without a prefix" do
    get "/up"
    assert_response :success
  end

  test "html lang and direction attributes follow the language" do
    { ru: "ltr", en: "ltr", pt: "ltr", fr: "ltr", de: "ltr", it: "ltr", pl: "ltr", id: "ltr", ar: "rtl" }.each do |locale, direction|
      get "/#{locale}/games"
      assert_select "html[lang=?][dir=?]", locale.to_s, direction
    end
  end

  test "language switcher shows the current language name and accessible choices" do
    get "/ru/games"
    assert_select "nav button[aria-label=?][aria-haspopup='true'][aria-expanded='false']", "Изменить язык", text: "Русский", count: 2
    assert_select "nav [data-language-menu-target='menu'].hidden.bg-surface-raised", count: 2
    assert_select "nav a[href=?][lang='en']", "/en/games", text: "English"
    assert_select "nav a[href=?][lang='ru'][aria-current='true']", "/ru/games", text: "Русский"

    get "/en/games"
    assert_select "nav button[aria-label=?][aria-haspopup='true'][aria-expanded='false']", "Change language", text: "English", count: 2
    assert_select "nav a[href=?][lang='ru']", "/ru/games", text: "Русский"

    get "/es/games"
    assert_select "nav button[aria-label=?][aria-haspopup='true'][aria-expanded='false']", "Cambiar idioma", text: "Español", count: 2
    assert_select "nav a[href=?][lang='es'][aria-current='true']", "/es/games", text: "Español"

    get "/pt/games"
    assert_select "nav button[aria-label=?][aria-haspopup='true'][aria-expanded='false']", "Alterar idioma", text: "Português", count: 2
    assert_select "nav a[href=?][lang='pt'][aria-current='true']", "/pt/games", text: "Português"

    get "/fr/games"
    assert_select "nav button[aria-label=?][aria-haspopup='true'][aria-expanded='false']", "Changer de langue", text: "Français", count: 2
    assert_select "nav a[href=?][lang='fr'][aria-current='true']", "/fr/games", text: "Français"

    get "/ar/games"
    assert_select "nav button[aria-label=?][aria-haspopup='true'][aria-expanded='false']", "تغيير اللغة", text: "العربية", count: 2
    assert_select "nav a[href=?][lang='ar'][aria-current='true']", "/ar/games", text: "العربية"

    get "/it/games"
    assert_select "nav button[aria-label=?][aria-haspopup='true'][aria-expanded='false']", "Cambia lingua", text: "Italiano", count: 2
    assert_select "nav a[href=?][lang='it'][aria-current='true']", "/it/games", text: "Italiano"

    get "/pl/games"
    assert_select "nav button[aria-label=?][aria-haspopup='true'][aria-expanded='false']", "Zmień język", text: "Polski", count: 2
    assert_select "nav a[href=?][lang='pl'][aria-current='true']", "/pl/games", text: "Polski"

    get "/id/games"
    assert_select "nav button[aria-label=?][aria-haspopup='true'][aria-expanded='false']", "Ubah bahasa", text: "Bahasa Indonesia", count: 2
    assert_select "nav a[href=?][lang='id'][aria-current='true']", "/id/games", text: "Bahasa Indonesia"
  end

  test "language switcher keeps the current page" do
    get "/ru/session/new"
    assert_select "nav a[href=?][lang='en']", "/en/session/new", text: "English"

    get "/pt/session/new"
    assert_select "nav a[href=?][lang='en']", "/en/session/new", text: "English"

    get "/it/session/new"
    assert_select "nav a[href=?][lang='en']", "/en/session/new", text: "English"

    get "/pl/session/new"
    assert_select "nav a[href=?][lang='en']", "/en/session/new", text: "English"

    get "/id/session/new"
    assert_select "nav a[href=?][lang='en']", "/en/session/new", text: "English"
  end

  test "mobile menu groups preferences and account separately from navigation" do
    get "/en/games"
    assert_select "#mobile-navigation p", text: "Preferences"
    assert_select "#mobile-navigation p", text: "Account"
    assert_select "#mobile-navigation a", text: "Tests"
  end
end
