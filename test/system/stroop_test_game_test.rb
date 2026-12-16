require_relative "application_system_test_case"

# Plays the real Stroop game in headless Chrome: translated texts, the color
# buttons keep their English data-color keys, and results are stored by condition.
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

  test "english texts are shown" do
    start_game(:en)

    assert_selector "h1", text: "Stroop test"
    assert_text "Press \"Start\""
    assert_button "Start"
  end

  test "russian texts are shown and color keys stay in English" do
    start_game(:ru)
    assert_selector "h1", text: "Тест Струпа"
    click_on "Начать"

    assert_button "Красный"
    assert_button "Зелёный"
    assert_selector "button[data-color=red]", text: "Красный"
    assert_selector "button[data-color=yellow]", text: "Жёлтый"
  end

  test "a full play-through stores all 80 trials and condition metrics" do
    start_game(:en)
    session = set_stimulus_duration(50)
    click_on "Start"

    assert_text "Game over!", wait: 40
    session.reload
    assert_not_nil session.played_at

    result = session.result
    assert_equal 80, result["trials"].size
    assert(result["trials"].all? { |trial| trial["answer"].nil? && trial["rt_ms"].nil? && trial["correct"] == false })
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
    assert_text "Game over!", wait: 30

    first = session.reload.result["trials"].first
    assert_equal "red", first["answer"]
    assert_kind_of Integer, first["rt_ms"]
    assert_includes %w[congruent incongruent neutral], first["condition"]
    assert_equal session.setup_game["sequence"].first["ink_color"], first["ink_color"]
  end
end
