require_relative "application_system_test_case"
require_relative "../test_helpers/result_fetch_stub"

# Plays the real adaptive game in headless Chrome: the rule screen before each
# part, two answer buttons, and the trials stored through the submit url.
class AdaptiveReactionTestGameTest < ApplicationSystemTestCase
  setup do
    Games::Registry.sync!
    @game = Game.find_by!(system_name: "adaptive_reaction_test")
  end

  def start_game(locale)
    visit game_path(@game, locale: locale)
    click_on I18n.t("games.show.play", locale: locale)
  end

  test "english texts and the rule of part 1 are shown" do
    start_game(:en)
    assert_selector "button.game-action-button", text: "Start"
    click_on "Start"

    assert_selector "button.game-action-button", text: "Begin"
    click_on "Begin"
    assert_selector "button.game-action-button[data-button=a]"
    assert_selector "button.game-action-button[data-button=b]"
    assert_text "Part 1 of 3"
    assert_text "Rule: red is A, green is B"
    assert_no_button "Begin"
  end

  test "russian texts are shown" do
    start_game(:ru)
    click_on "Начать"

    assert_text "Правило: красный это А, зелёный это Б"
    assert_button "Приступить"
  end

  # The server only checks the colors, so the pauses are shortened to keep the test quick.
  # The page is refreshed, so install a fetch stub or change the submit url only after this.
  # With stimuli_per_part each part is cut to its first n stimuli. The server checks the trial
  # count against the stored setup, so the shorter stored sequence is accepted.
  def shorten_pauses(stimulus_duration: 600, stimuli_per_part: nil)
    assert_button "Start" # the play page is loaded, so the session exists
    session = GameSession.where.not(setup_game: nil).order(:id).last
    setup = session.setup_game
    setup["sequence"].transform_values! do |part|
      part = part.first(stimuli_per_part) if stimuli_per_part
      part.map { |_delay, color| [ 50, color ] }
    end
    setup["stimulus_duration"] = stimulus_duration
    session.update!(setup_game: setup)
    page.refresh
  end

  # Plays the three parts; with answer_first the first stimulus of part 1 is answered with A.
  def play_all_parts(answer_first: true)
    rules = { 1 => "Rule: red is A, green is B", 2 => "Rule: red is B, green is A", 3 => "Rule: red is A, green is B" }

    3.times do |index|
      assert_text rules.fetch(index + 1), wait: 60
      click_on "Begin"
      next unless answer_first && index.zero?

      # Answer the first stimulus as soon as the circle shows its color.
      assert_selector "[data-games--adaptive-reaction-test-target=circle].bg-stimulus-red, " \
                      "[data-games--adaptive-reaction-test-target=circle].bg-stimulus-green", wait: 5
      find("button[data-button=a]").click
    end
  end

  def status_text
    find("[data-games--adaptive-reaction-test-target='status']").text
  end

  test "a real play-through stores 105 trials, the first answer and the swapped rule" do
    start_game(:en)
    shorten_pauses
    click_on "Start"
    play_all_parts

    assert_text "Test finished!", wait: 240
    session = GameSession.order(:id).last
    # The result is sent right after the finish text appears, so wait for it.
    Timeout.timeout(10) { sleep 0.2 until session.reload.played_at }
    trials = session.result["trials"]
    assert_equal 105, trials.size
    assert_equal [ 1, 2, 3 ], trials.map { |trial| trial["phase"] }.uniq
    assert_equal "a", trials.first["pressed"]
    assert_kind_of Integer, trials.first["rt_ms"]
    assert(trials.drop(1).all? { |trial| trial["pressed"].nil? && trial["correct"] == false })
  end

  test "the server-rendered phase table appears when the test ends" do
    start_game(:en)
    shorten_pauses(stimulus_duration: 100, stimuli_per_part: 3)
    click_on "Start"
    play_all_parts(answer_first: false)

    assert_selector "[data-games--adaptive-reaction-test-target='serverResult'] [data-adaptive-phase-results]", wait: 240
    assert_selector "[data-games--adaptive-reaction-test-target='serverResult'] [data-metric]"
    assert_equal I18n.t("games.adaptive_reaction_test.ui.finished", locale: :en), status_text
    assert_link I18n.t("game_sessions.result.repeat", locale: :en), href: game_game_sessions_path(game_id: @game, locale: :en)
    assert_link I18n.t("game_sessions.result.back_to_games", locale: :en), href: games_path(locale: :en)
  end

  test "the exact server fragment is shown and no local figure stands in for it" do
    start_game(:en)
    shorten_pauses(stimulus_duration: 100, stimuli_per_part: 3)
    ResultFetchStub.install(page, html: "<p data-stub-result>SERVER</p>")
    click_on "Start"
    play_all_parts(answer_first: false)

    assert_selector "[data-games--adaptive-reaction-test-target='serverResult'] [data-stub-result]", exact_text: "SERVER", wait: 240
    assert_no_selector "[data-adaptive-phase-results]"
    assert_no_selector "[data-metric]"
    assert_equal I18n.t("games.adaptive_reaction_test.ui.finished", locale: :en), status_text
  end

  test "a failed submission shows an unconfirmed message and no result" do
    start_game(:en)
    shorten_pauses(stimulus_duration: 100, stimuli_per_part: 3)
    controller = find("[data-controller='games--adaptive-reaction-test']", visible: true)
    page.execute_script(
      "arguments[0].setAttribute(arguments[1], arguments[2])",
      controller,
      "data-games--adaptive-reaction-test-submit-url-value",
      "/no_such_path/submit_result"
    )
    click_on "Start"
    play_all_parts(answer_first: false)

    assert_text I18n.t("games.adaptive_reaction_test.ui.save_failed", locale: :en), wait: 240
    assert_no_selector "[data-adaptive-phase-results]"
    assert_no_selector "[data-metric]"
    assert_no_text "Test finished!"
    assert_no_selector "[data-result-action]"
  end
end
