require_relative "application_system_test_case"

# Plays the real N-back game in headless Chrome: localized instructions,
# autonomous stimulus playback, and one persisted result submission.
class NbackGameTest < ApplicationSystemTestCase
  setup do
    Games::Registry.sync!
    @game = Game.find_by!(system_name: "nback")
  end

  def start_game(locale)
    visit game_path(@game, locale: locale)
    click_on I18n.t("games.show.play", locale: locale)
  end

  def current_session
    @game.game_sessions.order(:created_at, :id).last
  end

  def set_stimulus_duration(duration)
    controller = find("[data-controller='games--nback']", visible: true)
    page.execute_script(
      "arguments[0].setAttribute(arguments[1], arguments[2])",
      controller,
      "data-games--nback-stimulus-duration-value",
      duration.to_s
    )
    current_session
  end

  test "english instructions explain the N-back rule" do
    start_game(:en)

    assert_selector "h1", text: "N-Back (N=2)"
    assert_text "first two stimuli cannot be targets"
    assert_button "Start"
    assert_button "Match", disabled: true
  end

  test "russian instructions and controls are shown" do
    start_game(:ru)

    assert_selector "h1", text: "N-Back (N=2)"
    assert_text "Первые два стимула не могут быть целевыми"
    assert_button "Начать"
    assert_button "Совпадает", disabled: true
    assert_text "Попадания"
    assert_text "Ложные срабатывания"
  end

  test "a full play-through stores 50 trials and server-derived metrics" do
    start_game(:ru)
    session = set_stimulus_duration(10)
    click_on "Начать"
    assert_button "Совпадает", disabled: true
    assert_button "Совпадает", disabled: false, wait: 5

    assert_text "Игра окончена!", wait: 30
    session.reload
    assert_not_nil session.played_at

    result = session.result
    assert_equal 50, result["trials"].size
    assert(result["trials"].all? { |trial| [ true, false ].include?(trial["pressed"]) })
    assert_equal 12, result["metrics"]["target_trials"]
    assert_equal 38, result["metrics"]["non_target_trials"]
    assert_equal 12, result["metrics"]["misses"]
    assert_equal 0, result["metrics"]["hits"]
    assert_equal 0, result["metrics"]["false_alarms"]
    assert_equal 0.0, result["metrics"]["hit_rate"]
    assert_equal 0.0, result["metrics"]["false_alarm_rate"]
    assert_equal 0.0, session.metric
    assert_equal 0.0, session.metric_secondary
  end

  test "a Match response to either of the first two stimuli is a false alarm" do
    start_game(:en)
    session = set_stimulus_duration(1_000)
    click_on "Start"

    find("[data-games--nback-target='stimulus']", text: /\A[1-9]\z/, wait: 5)
    click_on "Match"

    controller = find("[data-controller='games--nback']", visible: true)
    page.execute_script(
      "arguments[0].setAttribute(arguments[1], arguments[2])",
      controller,
      "data-games--nback-stimulus-duration-value",
      "10"
    )

    assert_text "Game over!", wait: 30
    metrics = session.reload.result["metrics"]
    assert_equal 1, metrics["false_alarms"]
    assert_equal 0, metrics["hits"]
  end
end
