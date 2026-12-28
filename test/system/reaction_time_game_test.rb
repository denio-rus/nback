require_relative "application_system_test_case"
require_relative "../test_helpers/result_fetch_stub"

class ReactionTimeGameTest < ApplicationSystemTestCase
  setup do
    Games::Registry.sync!
    @game = Game.find_by!(system_name: "reaction_time")
  end

  def start_game(locale, practice: 0, trials: 2, foreperiod: 1_000, first_foreperiod: 4_000)
    @session = @game.game_sessions.create!(
      setup_game: {
        "practice_intervals" => Array.new(practice, foreperiod),
        "intervals" => [ first_foreperiod ] + Array.new(trials - 1, foreperiod)
      }
    )
    visit play_game_game_session_path(@game, @session, locale: locale)
  end

  def status_text
    find("[data-games--reaction-time-target='status']").text
  end

  def start_test(locale)
    click_on I18n.t("games.reaction_time.ui.start", locale: locale)
  end

  def response_area
    find("[data-games--reaction-time-target='circle']")
  end

  def play_through(count)
    count.times do
      assert_selector "[data-games--reaction-time-target=circle].bg-success", wait: 6
      find("body").send_keys(:space)
    end
  end

  def play_through_with_mouse(count)
    count.times do
      assert_selector "[data-games--reaction-time-target=circle].bg-success", wait: 6
      response_area.click
    end
  end

  test "english texts are shown and the controller connects" do
    start_game(:en)
    assert_selector "h1", text: "Simple reaction time"
    assert_button "Start"
    assert_selector "button.game-action-button", text: "Start"
    assert_selector "button.game-action-button[data-games--reaction-time-target=circle]"
  end

  test "russian texts are shown" do
    start_game(:ru)
    assert_selector "h1", text: "Тест простой реакции"
    assert_button "Начать"
  end

  test "the start button disappears and the response area accepts mouse clicks" do
    start_game(:en)
    start_test(:en)
    assert_no_button "Start"
    play_through_with_mouse(2)
    assert_text "Test finished!", wait: 10
    assert_selector "[data-games--reaction-time-target='serverResult'] [data-metric]"
    assert_link I18n.t("game_sessions.result.repeat", locale: :en), href: game_game_sessions_path(game_id: @game, locale: :en)
    assert_link I18n.t("game_sessions.result.back_to_games", locale: :en), href: games_path(locale: :en)
  end

  test "practice trials are excluded and false starts are stored separately" do
    start_game(:ru, practice: 4, trials: 20)
    start_test(:ru)
    4.times do |index|
      assert_text "Тренировка #{index + 1} / 4", wait: 5
      assert_selector "[data-games--reaction-time-target=circle].bg-success", wait: 5
      find("body").send_keys(:space)
    end
    assert_text "1 / 20", wait: 5
    find("body").send_keys(:space)
    assert_text "Фальстарт", wait: 3
    19.times do |index|
      assert_text "#{index + 2} / 20", wait: 5
      assert_selector "[data-games--reaction-time-target=circle].bg-success", wait: 5
      find("body").send_keys(:space)
    end
    assert_text "Тест завершён!", wait: 10
    assert_selector "[data-games--reaction-time-target='serverResult'] [data-metric]"
    assert_no_selector "[data-games--reaction-time-target='results']"
    assert_equal I18n.t("games.reaction_time.ui.finished", locale: :ru), status_text
    session = @session.reload
    trials = session.result["trials"]
    assert_not_nil session.played_at
    assert_equal 20, trials.size
    assert_equal 1, session.result["false_starts"]
    assert_equal 0, session.result["misses"]
    assert_equal 1, trials.count { |trial| trial["outcome"] == "false_start" }
    assert_equal 19, trials.count { |trial| trial["outcome"] == "valid" }
    assert_nil trials.first["rt_ms"]
    assert_not_nil session.metric
    assert_equal 1.0, session.metric_secondary
  end

  test "only the latest measured attempt result is displayed" do
    start_game(:en)
    start_test(:en)

    assert_text "1 / 2", wait: 6
    assert_selector "[data-games--reaction-time-target=circle].bg-success", wait: 6
    find("body").send_keys(:space)
    first_result = find("[data-games--reaction-time-target='results']").text
    assert_match(/\A\d+ ms\z/, first_result)

    assert_text "2 / 2", wait: 5
    assert_selector "[data-games--reaction-time-target=circle].bg-success", wait: 6
    find("body").send_keys(:space)
    latest_result = find("[data-games--reaction-time-target='results']").text
    assert_match(/\A\d+ ms\z/, latest_result)
    assert_equal 0, find("[data-games--reaction-time-target='results']").all(:xpath, "./*").size

    assert_text "Test finished!", wait: 10
    assert_no_selector "[data-games--reaction-time-target='results']"
  end

  test "the exact server fragment is shown and no local figure stands in for it" do
    start_game(:en)
    ResultFetchStub.install(page, html: "<p data-stub-result>SERVER</p>")
    start_test(:en)
    play_through(2)
    assert_selector "[data-games--reaction-time-target='serverResult'] [data-stub-result]", exact_text: "SERVER", wait: 10
    assert_no_selector "[data-metric]"
    assert_no_selector "[data-games--reaction-time-target='results']"
    assert_equal I18n.t("games.reaction_time.ui.finished", locale: :en), status_text
  end

  test "a failed submission shows an unconfirmed message and no result" do
    start_game(:en)
    controller = find("[data-controller='games--reaction-time']", visible: true)
    page.execute_script("arguments[0].setAttribute(arguments[1], arguments[2])", controller,
      "data-games--reaction-time-submit-url-value", "/no_such_path/submit_result")
    start_test(:en)
    play_through(2)
    assert_text I18n.t("games.reaction_time.ui.save_failed", locale: :en), wait: 10
    assert_no_selector "[data-metric]"
    assert_no_selector "[data-games--reaction-time-target='results']"
    assert_no_text "Test finished!"
    assert_no_selector "[data-result-action]"
  end
end
