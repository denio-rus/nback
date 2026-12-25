require "test_helper"

class LayoutLocalizationTest < ActionDispatch::IntegrationTest
  setup do
    Games::Registry.sync!
    @game = Game.find_by!(system_name: "nback")
  end

  test "navigation uses Tests in English" do
    get "/en/games"

    assert_select "nav a", text: "Tests"
    assert_select "nav a", text: "Sign in"
    assert_select "nav a", text: "Sign up"
  end

  test "navigation uses Тесты in Russian" do
    get "/ru/games"

    assert_select "nav a", text: "Тесты"
    assert_select "nav a", text: "Войти"
    assert_select "nav a", text: "Регистрация"
  end

  test "navigation is in Spanish for /es" do
    get "/es/games"

    assert_select "nav a", text: "Pruebas"
    assert_select "nav a", text: "Iniciar sesión"
    assert_select "nav a", text: "Registrarse"
  end

  test "navigation is in Portuguese for /pt" do
    get "/pt/games"

    assert_select "nav a", text: "Testes"
    assert_select "nav a", text: "Entrar"
    assert_select "nav a", text: "Cadastrar-se"
  end

  test "signed in navigation links the nickname to the profile" do
    user = users(:one)
    sign_in_as(user)

    get "/ru/games"

    assert_select "nav a[href='#{user_path(user, locale: :ru)}']", text: user.nickname
    assert_select "nav a", text: "Профиль", count: 0
    assert_select "nav button", text: "Выйти"
  end

  test "games list has a localized details button and no placeholder level badge" do
    get "/en/games"

    assert_select "button[disabled]", text: "Details", minimum: 1
    assert_no_match(/Уровень|Level 1/, response.body)
  end

  test "game page has a localized play button" do
    get game_path(@game, locale: :ru)

    assert_select "a", text: "Играть"
  end

  test "Spanish game page has a localized play button" do
    get game_path(@game, locale: :es)

    assert_select "a", text: "Jugar"
  end

  test "Portuguese game page has a localized play button" do
    get game_path(@game, locale: :pt)

    assert_select "a", text: "Fazer o teste"
  end

  # Game partials (app/views/games/_<name>.html.erb) are localized in Task 2.6,
  # which extends this check to them.
  test "layout and games pages contain no hardcoded Cyrillic text" do
    files = Dir[Rails.root.join("app/views/layouts/**/*.erb")] +
            Dir[Rails.root.join("app/views/games/{index,show}.html.erb")]
    offenders = files.select do |file|
      # Allow Cyrillic only in ERB comments.
      File.read(file).gsub(/<%#.*?%>/m, "").gsub(/<!--.*?-->/m, "").match?(/\p{Cyrillic}/)
    end

    assert_empty offenders.map { |path| path.sub(Rails.root.to_s + "/", "") },
                 "Move these texts to config/locales"
  end
end
