require_relative "application_system_test_case"

# Plays the real reaction_time game in headless Chrome: translated texts,
# the Rails-built submit url and the stored result.
class ReactionTimeGameTest < ApplicationSystemTestCase
  setup do
    Games::Registry.sync!
    @game = Game.find_by!(system_name: "reaction_time")
  end

  def start_game(locale)
    visit game_path(@game, locale: locale)
    click_on I18n.t("games.show.play", locale: locale)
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

  test "practice trials are excluded and measured trials store valid responses and false starts" do
    start_game(:ru)
    click_on "Начать тест"

    # Practice trials are displayed but never included in the submitted result.
    4.times do |index|
      assert_text "Тренировка #{index + 1} / 4", wait: 10
      assert_selector "[data-games--reaction-time-target=circle].bg-success", wait: 7
      find("body").send_keys(:space)
    end

    # A key press during the foreperiod is a false start, not a reaction time.
    assert_text "Попытка 1 / 20", wait: 10
    find("body").send_keys(:space)
    assert_text "Попытка 1: фальстарт", wait: 3

    # The remaining measured trials respond only after the green signal.
    (2..20).each do |index|
      assert_text "Попытка #{index} / 20", wait: 10
      assert_selector "[data-games--reaction-time-target=circle].bg-success", wait: 7
      find("body").send_keys(:space)
      assert_text "Попытка #{index}: ", wait: 3
    end

    assert_text "Тест завершён!", wait: 20
    session = GameSession.order(:id).last
    assert_not_nil session.reload.played_at
    assert_equal 20, session.result["trials"].size
    assert_equal 1, session.result["false_starts"]
    assert_equal 0, session.result["misses"]
    assert_equal 1, session.result["trials"].count { |trial| trial["false_start"] }
    assert_equal 1, session.result["trials"].count { |trial| trial["rt_ms"].nil? }
    assert_not_nil session.result["median_rt"]
    assert_not_nil session.metric
    assert_equal 0.0, session.metric_secondary
  end
end
