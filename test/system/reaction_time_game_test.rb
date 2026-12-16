require_relative "application_system_test_case"

class ReactionTimeGameTest < ApplicationSystemTestCase
  setup do
    Games::Registry.sync!
    @game = Game.find_by!(system_name: "reaction_time")
  end

  def start_game(locale)
    visit game_path(@game, locale: locale)
    click_on I18n.t("games.show.play", locale: locale)

    assert_current_path %r{/game_sessions/\\d+/play$}, wait: 10
    session_match = page.current_path.match(%r{/game_sessions/([^/]+)/play$})
    raise "Expected to be redirected to the newly created game session, got #{page.current_path}" unless session_match

    @session = GameSession.find(session_match[1])
    @session.update!(
      setup_game: {
        "practice_intervals" => Array.new(4, 1_000),
        "intervals" => [ 4_000 ] + Array.new(19, 1_000)
      }
    )
    visit play_game_game_session_path(@game, @session, locale: locale)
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
end
