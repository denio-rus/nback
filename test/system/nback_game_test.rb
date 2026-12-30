require_relative "application_system_test_case"
require_relative "../test_helpers/result_fetch_stub"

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
    assert_selector "button.game-action-button", text: "Start"
    assert_no_button "Match"
  end

  test "russian instructions and controls are shown" do
    start_game(:ru)

    assert_selector "h1", text: "N-Back (N=2)"
    assert_text "Первые два стимула не могут быть целевыми"
    assert_button "Начать"
    assert_no_button "Совпадает"
    assert_no_text "Попадания"
    assert_no_text "Ложные срабатывания"
  end

  test "a full play-through stores 50 trials and server-derived metrics" do
    start_game(:ru)
    session = set_stimulus_duration(10)
    click_on "Начать"
    assert_no_button "Начать"
    assert_button "Совпадает", disabled: true
    assert_button "Совпадает", disabled: false, wait: 5

    assert_text "Тест завершён.", wait: 30
    session.reload
    assert_not_nil session.played_at

    result = session.result
    assert_equal 50, result["trials"].size
    assert(result["trials"].all? { |trial| [ true, false ].include?(trial["pressed"]) })
    assert_includes 12..14, result["metrics"]["target_trials"]
    assert_equal 50 - result["metrics"]["target_trials"], result["metrics"]["non_target_trials"]
    assert_equal result["metrics"]["target_trials"], result["metrics"]["misses"]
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
    assert_no_button "Start"
    assert_button "Match", disabled: true

    find("[data-games--nback-target='stimulus']", text: /\A[1-9]\z/, wait: 5)
    click_on "Match"
    stimulus = find("[data-games--nback-target='stimulus']")
    assert_includes stimulus["class"].split, "!bg-danger"

    controller = find("[data-controller='games--nback']", visible: true)
    page.execute_script(
      "arguments[0].setAttribute(arguments[1], arguments[2])",
      controller,
      "data-games--nback-stimulus-duration-value",
      "10"
    )

    assert_text "Test complete.", wait: 30
    metrics = session.reload.result["metrics"]
    assert_equal 1, metrics["false_alarms"]
    assert_equal 0, metrics["hits"]
  end

  def status_text
    find("[data-games--nback-target='status']").text
  end

  def play_to_the_end
    click_on "Start"
  end

  test "the test shows neutral progress without live scoring feedback" do
    start_game(:en)
    set_stimulus_duration(1_000)
    assert_no_selector "[role='progressbar']"
    assert_no_text "Hits:"
    assert_no_text "Misses:"
    assert_no_text "False alarms:"
    click_on "Start"
    assert_selector "[role='progressbar']"
    assert_equal "0", find("[role='progressbar']")["aria-valuenow"]
    assert_selector "[role='progressbar'][aria-valuenow='2']", wait: 5
    controller = find("[data-controller='games--nback']", visible: true)
    page.execute_script(
      "arguments[0].setAttribute(arguments[1], arguments[2])",
      controller,
      "data-games--nback-stimulus-duration-value",
      "10"
    )

    assert_selector "[data-games--nback-target='serverResult'] [data-nback-results]", wait: 30
    assert_selector "[data-games--nback-target='serverResult'] [data-metric]"
    assert_equal I18n.t("games.completion.anonymous", locale: :en), status_text
    assert_no_match(/\d/, status_text)
    assert_no_selector "[role='progressbar']"
    assert_no_text "Hits:"
    assert_link I18n.t("game_sessions.result.repeat", locale: :en), href: game_game_sessions_path(game_id: @game, locale: :en)
    assert_link I18n.t("game_sessions.result.back_to_games", locale: :en), href: games_path(locale: :en)
    sessions_before_repeat = @game.game_sessions.count
    click_link I18n.t("game_sessions.result.repeat", locale: :en)
    assert_button "Start"
    assert_equal sessions_before_repeat + 1, @game.game_sessions.count
  end

  test "the exact server fragment is shown and no local figure stands in for it" do
    start_game(:en)
    ResultFetchStub.install(page, html: "<p data-stub-result>SERVER</p>")
    set_stimulus_duration(10)
    play_to_the_end

    assert_selector "[data-games--nback-target='serverResult'] [data-stub-result]", exact_text: "SERVER", wait: 30
    assert_no_selector "[data-nback-results]"
    assert_equal I18n.t("games.completion.anonymous", locale: :en), status_text
    assert_no_selector "[role='progressbar']"
  end

  test "a failed submission shows an unconfirmed message and no result" do
    start_game(:en)
    set_stimulus_duration(10)
    controller = find("[data-controller='games--nback']", visible: true)
    page.execute_script(
      "arguments[0].setAttribute(arguments[1], arguments[2])",
      controller,
      "data-games--nback-submit-url-value",
      "/no_such_path/submit_result"
    )
    play_to_the_end

    assert_text I18n.t("games.nback.ui.submission_failed", locale: :en), wait: 30
    assert_no_selector "[data-nback-results]"
    assert_no_selector "[data-metric]"
    assert_no_selector "[role='progressbar']"
    assert_no_text "Test complete."
    assert_no_selector "[data-result-action]"
  end
end
