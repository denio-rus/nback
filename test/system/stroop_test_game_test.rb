require_relative "application_system_test_case"
require_relative "../test_helpers/result_fetch_stub"

# Plays the real Stroop game in headless Chrome: translated stimuli and UI,
# stable English color keys, and results stored by condition.
class StroopTestGameTest < ApplicationSystemTestCase
  setup do
    Games::Registry.sync!
    @game = Game.find_by!(system_name: "stroop_test")
  end

  def start_game(locale)
    visit game_path(@game, locale: locale)
    click_on I18n.t("games.show.play", locale: locale)
  end

  def current_session
    @game.game_sessions.order(:created_at, :id).last
  end

  def set_stimulus_duration(duration)
    controller = find("[data-controller='games--stroop-test']", visible: true)
    page.execute_script(
      "arguments[0].setAttribute(arguments[1], arguments[2])",
      controller,
      "data-games--stroop-test-stimulus-duration-value",
      duration.to_s
    )
    current_session
  end

  def stimulus_words
    controller = find("[data-controller='games--stroop-test']", visible: true)
    sequence = JSON.parse(controller["data-games--stroop-test-sequence-value"])
    sequence.map { |trial| trial.fetch("word") }.uniq
  end

  test "english texts and stimulus words are shown" do
    start_game(:en)

    assert_selector "h1", text: "Stroop test"
    assert_text "Press \"Start\""
    assert_button "Start"
    assert_selector "button.game-action-button", text: "Start"
    assert_includes stimulus_words, "red"
    assert_includes stimulus_words, "green"
  end

  test "russian texts and stimulus words are shown while color keys stay in English" do
    start_game(:ru)
    assert_selector "h1", text: "Тест Струпа"
    click_on "Начать"

    assert_button "Красный"
    assert_button "Зелёный"
    assert_selector "button[data-color=red]", text: "Красный"
    assert_selector "button[data-color=yellow].game-action-button", text: "Жёлтый"
    assert_includes stimulus_words, "красный"
    assert_includes stimulus_words, "зелёный"
  end

  test "Spanish texts and stimulus words are shown while color keys stay stable" do
    start_game(:es)
    click_on "Empezar"

    assert_selector "h1", text: "Prueba de Stroop"
    assert_button "Rojo"
    assert_selector "button[data-color=red]", text: "Rojo"
    assert_includes stimulus_words, "rojo"
    assert_includes stimulus_words, "verde"
  end

  test "a full play-through stores all 80 trials and condition metrics" do
    start_game(:en)
    session = set_stimulus_duration(50)
    click_on "Start"

    assert_text "Test complete.", wait: 40
    session.reload
    assert_not_nil session.played_at

    result = session.result
    assert_equal 80, result["trials"].size
    assert(result["trials"].all? { |trial| trial["answer"].nil? && trial["rt_ms"].nil? && trial["outcome"] == "miss" })
    assert(result["trials"].all? { |trial| %w[congruent incongruent neutral].include?(trial["condition"]) })
    assert_equal({ "congruent" => 30, "incongruent" => 30, "neutral" => 20 },
      result["trials"].map { |trial| trial["condition"] }.tally)
    assert_equal [ 30, 30, 20 ], %w[congruent incongruent neutral].map { |condition| result["condition_metrics"][condition]["trials"] }
    assert_equal [ 30, 30, 20 ], %w[congruent incongruent neutral].map { |condition| result["condition_metrics"][condition]["omissions"] }
    assert_equal [ nil, nil, nil ], result["contrasts"].values
  end

  test "a real click is stored with its answer, reaction time and condition" do
    start_game(:en)
    session = set_stimulus_duration(300)
    click_on "Start"

    find("button[data-color=red]:not([disabled])", wait: 5).click
    assert_text "Test complete.", wait: 30

    first = session.reload.result["trials"].first
    assert_equal "red", first["answer"]
    assert_kind_of Integer, first["rt_ms"]
    assert_includes %w[congruent incongruent neutral], first["condition"]
    assert_equal session.setup_game["sequence"].first["ink_color"], first["ink_color"]
  end

  def status_text
    find("[data-games--stroop-test-target='status']").text
  end

  def play_to_the_end
    click_on "Start"
  end

  test "the server-rendered result uses cards without horizontal overflow on mobile" do
    start_game(:en)
    page.driver.browser.manage.window.resize_to(390, 844)
    set_stimulus_duration(50)
    assert_selector "[data-games--stroop-test-target='liveStats']"
    play_to_the_end

    assert_selector "[data-games--stroop-test-target='serverResult'] [data-condition-card]", count: 3, wait: 40
    assert_no_selector "[data-games--stroop-test-target='serverResult'] [data-condition-results] table"
    assert_equal 1, page.evaluate_script("getComputedStyle(document.querySelector('[data-condition-results] > div')).flexDirection === 'column' ? 1 : 0")
    assert_equal 0, page.evaluate_script("document.querySelector('[data-condition-results]').scrollWidth - document.querySelector('[data-condition-results]').clientWidth")
    assert_no_selector "[data-condition-card] details[open]"
    assert_selector "[data-games--stroop-test-target='serverResult'] [data-condition-results]", wait: 40
    assert_selector "[data-games--stroop-test-target='serverResult'] [data-metric]"
    assert_equal I18n.t("games.completion.anonymous", locale: :en), status_text
    assert_no_match(/\d/, status_text)
    assert_no_selector "[data-games--stroop-test-target='liveStats']"
    assert_link I18n.t("game_sessions.result.repeat", locale: :en), href: game_game_sessions_path(game_id: @game, locale: :en)
    assert_link I18n.t("game_sessions.result.back_to_games", locale: :en), href: games_path(locale: :en)
  end

  test "the exact server fragment is shown and no local figure stands in for it" do
    start_game(:en)
    set_stimulus_duration(50)
    ResultFetchStub.install(page, html: "<p data-stub-result>SERVER</p>")
    play_to_the_end

    assert_selector "[data-games--stroop-test-target='serverResult'] [data-stub-result]", exact_text: "SERVER", wait: 40
    assert_no_selector "[data-condition-results]"
    assert_equal I18n.t("games.completion.anonymous", locale: :en), status_text
    assert_no_selector "[data-games--stroop-test-target='liveStats']"
  end

  test "a failed submission shows an unconfirmed message and no result" do
    start_game(:en)
    set_stimulus_duration(50)
    assert_selector "[data-games--stroop-test-target='liveStats']"
    controller = find("[data-controller='games--stroop-test']", visible: true)
    page.execute_script(
      "arguments[0].setAttribute(arguments[1], arguments[2])",
      controller,
      "data-games--stroop-test-submit-url-value",
      "/no_such_path/submit_result"
    )
    play_to_the_end

    assert_text I18n.t("games.stroop_test.ui.save_failed", locale: :en), wait: 40
    assert_no_selector "[data-condition-results]"
    assert_no_selector "[data-metric]"
    assert_no_selector "[data-games--stroop-test-target='liveStats']"
    assert_no_text "Test complete."
    assert_no_selector "[data-result-action]"
  end
end
