require "test_helper"

class GameSessionsControllerTest < ActionDispatch::IntegrationTest
  setup do
    Games::Registry.sync!
    @game = Game.find_by!(system_name: "nback")
    @user = users(:one)
  end

  def start_session
    post game_game_sessions_path(@game)
    GameSession.order(:id).last
  end

  # One trial per stimulus. Every answer is right except the first one: there is
  # nothing to match yet, so pressing Match there is exactly one error.
  def valid_result(session)
    sequence = session.setup_game["sequence"]
    n = session.setup_game["n"]
    trials = sequence.each_index.map do |index|
      match = index >= n && sequence[index] == sequence[index - n]
      { rt_ms: nil, phase: nil, pressed: index.zero? ? true : match }
    end
    { trials: trials }
  end

  def submit(session, result, game: @game)
    post submit_result_game_game_session_path(game, session), params: { result: result }, as: :json
  end

  test "opening a completed session redirects its owner to the result" do
    sign_in_as(@user)
    session = start_session
    submit(session, valid_result(session))
    assert_response :success

    get play_game_game_session_path(@game, session)

    assert_redirected_to game_session_path(session)
  end

  test "opening a completed anonymous session redirects to the game page" do
    session = start_session
    submit(session, valid_result(session))
    assert_response :success

    get play_game_game_session_path(@game, session)

    assert_redirected_to game_path(@game)
  end

  test "an unfinished session remains playable" do
    sign_in_as(@user)
    session = start_session

    get play_game_game_session_path(@game, session)

    assert_response :success
  end

  test "submit_result stores only whitelisted keys" do
    session = start_session

    submit(session, valid_result(session).merge(evil: 1))

    assert_response :success
    stored = session.reload.result
    assert_equal %w[format metrics trials], stored.keys.sort
    assert_equal 1, stored["format"]
    assert_equal [ "false_alarm" ], stored["trials"].first(1).map { |trial| trial["outcome"] }
    assert_not stored.key?("evil")
    assert_not_nil session.played_at
  end

  test "submit_result stores primary and secondary metrics" do
    session = start_session
    submit(session, valid_result(session))

    assert_in_delta 100.0, session.reload.metric, 0.01
    non_target_trials = session.setup_game["sequence"].size - session.setup_game["sequence"].each_index.count do |index|
      index >= session.setup_game["n"] &&
        session.setup_game["sequence"][index] == session.setup_game["sequence"][index - session.setup_game["n"]]
    end
    assert_in_delta (1.0 / non_target_trials * 100).round(1), session.metric_secondary, 0.01
  end

  test "submit_result rejects an impossible result with 422 and stores nothing" do
    session = start_session

    submit(session, { trials: [] })

    assert_response :unprocessable_entity
    assert_nil session.reload.result
    assert_nil session.played_at
  end

  test "submit_result accepts a result only once and keeps the first one" do
    sign_in_as(@user)
    session = start_session
    first = valid_result(session)
    submit(session, first)
    assert_response :success

    submit(session, { trials: first[:trials].map { |trial| trial.merge(pressed: !trial[:pressed]) } })

    assert_response :conflict
    kept = session.reload.result
    expected_hits = session.setup_game["sequence"].each_index.count do |index|
      index >= session.setup_game["n"] &&
        session.setup_game["sequence"][index] == session.setup_game["sequence"][index - session.setup_game["n"]]
    end
    assert_equal expected_hits, kept["trials"].count { |trial| trial["outcome"] == "hit" }
    assert_equal 100.0, kept.dig("metrics", "hit_rate")
    assert_equal 1, kept.dig("metrics", "false_alarms")
  end

  test "a session of a signed in user belongs to that user" do
    sign_in_as(@user)

    assert_equal @user.id, start_session.user_id
  end

  test "another user cannot submit to someone else's session" do
    sign_in_as(@user)
    session = start_session
    sign_out
    sign_in_as(users(:two))

    submit(session, valid_result(session))

    assert_response :not_found
    assert_nil session.reload.result
  end

  test "anonymous visitor cannot submit to a session that has a user" do
    sign_in_as(@user)
    session = start_session
    sign_out

    submit(session, valid_result(session))

    assert_response :not_found
    assert_nil session.reload.result
  end

  test "another user cannot open the play page of someone else's session" do
    sign_in_as(@user)
    session = start_session
    sign_out
    sign_in_as(users(:two))

    get play_game_game_session_path(@game, session)

    assert_response :not_found
  end

  test "anonymous play is allowed and stores no user" do
    session = start_session
    submit(session, valid_result(session))

    assert_response :success
    assert_nil session.reload.user_id
  end

  test "submit_result with a mismatching game id returns 404" do
    session = start_session
    other = Game.find_by!(system_name: "stroop_test")

    submit(session, valid_result(session), game: other)

    assert_response :not_found
    assert_nil session.reload.result
  end

  RESULT_MARKERS = {
    "nback" => "[data-nback-results]",
    "stroop_test" => "[data-condition-results]",
    "adaptive_reaction_test" => "[data-adaptive-phase-results]",
    "reaction_time" => "[data-reaction-time-results]"
  }.freeze

  def result_fragment = Nokogiri::HTML.fragment(JSON.parse(response.body)["html"])

  def start_session_for(game)
    post game_game_sessions_path(game)
    GameSession.order(:id).last
  end

  def sample_result_for(session)
    strategy = session.game.game_strategy
    strategy.sample_payload(JSON.parse(session.setup_game.to_json))
  end

  Games::Registry.system_names.each do |system_name|
    test "submit_result responds with the rendered result partial for #{system_name}" do
      game = Game.find_by!(system_name: system_name)
      session = start_session_for(game)

      submit(session, sample_result_for(session), game: game)

      assert_response :ok
      fragment = result_fragment
      assert_not_empty fragment.css("[data-metric]")
      marker = RESULT_MARKERS.fetch(system_name)
      assert_not_empty fragment.css(marker), "expected #{marker}" if marker
      assert_equal %w[html], JSON.parse(response.body).keys
    end
  end

  test "submit_result fragment shows the server-computed N-back hit rate, not a client value" do
    session = start_session
    # The client sends only the pressed flags; every target is missed here.
    submit(session, { trials: session.setup_game["sequence"].map { { pressed: false } } })

    assert_response :ok
    session.reload
    expected = ApplicationController.helpers.format_number(session.result.dig("metrics", "hit_rate"))
    assert_equal session.metric, session.result.dig("metrics", "hit_rate")
    hit_rate = result_fragment.css("[data-nback-results] dd").first.text.squish
    assert_includes hit_rate, "#{expected}%"
  end

  test "signed-in Reaction Time result includes the personal history chart and link" do
    sign_in_as(@user)
    game = Game.find_by!(system_name: "reaction_time")
    GameSession.create!(game: game, user: @user, setup_game: {}, result: {}, metric: 300,
                        metric_secondary: 0, played_at: 1.day.ago)
    session = start_session_for(game)
    submit(session, sample_result_for(session), game: game)

    assert_response :ok
    fragment = result_fragment
    assert_not_empty fragment.css("[data-reaction-time-history] [data-history-point]")
    assert_equal insight_path(game), fragment.at_css("[data-history-link]")["href"]
  end

  test "anonymous submit succeeds and the fragment has no link to the breakdown page" do
    session = start_session
    submit(session, valid_result(session))

    assert_response :ok
    fragment = result_fragment
    assert_not_empty fragment.css("[data-metric]")
    hrefs = fragment.css("a[href]").map { |node| node["href"] }
    assert_not hrefs.any? { |href| href.match?(%r{/game_sessions/#{session.id}\z}) }, hrefs.inspect
    assert_not_includes JSON.parse(response.body)["html"], game_session_path(session)
  end

  test "submit_result fragment metric equals the one on the show page for the owner" do
    sign_in_as(@user)
    session = start_session
    submit(session, valid_result(session))
    assert_response :ok
    fragment_metric = result_fragment.css("[data-metric]").first.text.squish

    get game_session_path(session)

    assert_equal css_select("[data-metric]").first.text.squish, fragment_metric
  end

  test "submit_result fragment follows the request locale" do
    session = start_session
    post submit_result_game_game_session_path(@game, session, locale: :ru),
      params: { result: valid_result(session) }, as: :json

    assert_response :ok
    assert_includes JSON.parse(response.body)["html"], I18n.t("games.nback.ui.hit_rate", locale: :ru)
  end

  test "failure responses carry no html" do
    session = start_session
    submit(session, { trials: [] })
    assert_response :unprocessable_entity
    assert_not JSON.parse(response.body).key?("html")

    submit(session, valid_result(session))
    assert_response :ok
    submit(session, valid_result(session))
    assert_response :conflict
    assert_not JSON.parse(response.body).key?("html")
  end

  test "an inactive game cannot be started" do
    @game.update!(active: false)

    assert_no_difference "GameSession.count" do
      post game_game_sessions_path(@game)
    end
    assert_response :not_found
  end
end
