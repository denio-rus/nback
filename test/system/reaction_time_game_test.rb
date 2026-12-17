require_relative "application_system_test_case"
require_relative "../test_helpers/result_fetch_stub"

class ReactionTimeGameTest < ApplicationSystemTestCase
  setup do
    Games::Registry.sync!
    @game = Game.find_by!(system_name: "reaction_time")
  end

  # Defaults give the production-sized setup used by the long play-through test.
  def start_game(locale, practice: 4, trials: 20, foreperiod: 1_000, first_foreperiod: 4_000)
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

  # Presses Space on every green circle, practice and measured trials alike.
  def play_through(count)
    count.times do
      assert_selector "[data-games--reaction-time-target=circle].bg-success", wait: 5
      find("body").send_keys(:space)
    end
  end

  test "english texts are shown and the controller connects" do
    start_game(:en)

    assert_selector "h1", text: "Simple reaction time"
    assert_text "Press \"Start\""
    assert_button "Start test"
  end

  test "russian texts are shown" do
    start_game(:ru)

    assert_selector "h1", text: "Тест простой реакции"
    assert_button "Начать тест"
  end

  test "practice trials are excluded and false starts are stored separately" do
    start_game(:ru)
    click_on "Начать тест"

    4.times do |index|
      assert_text "Тренировка #{index + 1} / 4", wait: 5
      assert_selector "[data-games--reaction-time-target=circle].bg-success", wait: 5
      find("body").send_keys(:space)
    end

    assert_text "Попытка 1 / 20", wait: 5
    find("body").send_keys(:space)
    assert_text "Попытка 1: фальстарт", wait: 3

    19.times do |index|
      trial_number = index + 2
      assert_text "Попытка #{trial_number} / 20", wait: 5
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

  test "the exact server fragment is shown and no local figure stands in for it" do
    start_game(:en, practice: 1, trials: 3, foreperiod: 300, first_foreperiod: 300)
    ResultFetchStub.install(page, html: "<p data-stub-result>SERVER</p>")
    click_on "Start test"
    play_through(4)

    assert_selector "[data-games--reaction-time-target='serverResult'] [data-stub-result]", exact_text: "SERVER", wait: 10
    assert_no_selector "[data-metric]"
    assert_no_selector "[data-games--reaction-time-target='results']"
    assert_equal I18n.t("games.reaction_time.ui.finished", locale: :en), status_text
  end

  test "a failed submission shows an unconfirmed message and no result" do
    start_game(:en, practice: 1, trials: 3, foreperiod: 300, first_foreperiod: 300)
    controller = find("[data-controller='games--reaction-time']", visible: true)
    page.execute_script(
      "arguments[0].setAttribute(arguments[1], arguments[2])",
      controller,
      "data-games--reaction-time-submit-url-value",
      "/no_such_path/submit_result"
    )
    click_on "Start test"
    play_through(4)

    assert_text I18n.t("games.reaction_time.ui.save_failed", locale: :en), wait: 10
    assert_no_selector "[data-metric]"
    assert_no_selector "[data-games--reaction-time-target='results']"
    assert_no_text "Test finished!"
  end
end
