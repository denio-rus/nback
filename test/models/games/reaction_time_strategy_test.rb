require "test_helper"

class Games::ReactionTimeStrategyTest < ActiveSupport::TestCase
  setup do
    @strategy = Games::ReactionTimeStrategy.new
    @setup = JSON.parse(@strategy.setup_game.to_json)
    @payload = @strategy.sample_payload(@setup)
  end

  test "metadata follows the contract" do
    assert_equal "vigilance", @strategy.category
    assert_equal "reaction_time@2", @strategy.spec_version
    assert_equal "ms", @strategy.primary_unit
    assert_equal "count", @strategy.secondary_unit
  end

  test "setup contains four practice and twenty measured foreperiods" do
    assert_equal 4, @setup["practice_intervals"].size
    assert_equal 20, @setup["intervals"].size
    (@setup["practice_intervals"] + @setup["intervals"]).each do |interval|
      assert interval.between?(1_000, 4_000)
    end
    assert_not @setup.key?("locales")
  end

  test "sample payload passes validation" do
    assert @strategy.validate_result(@setup, @payload)
  end

  test "validation accepts shorter sessions using their configured interval count" do
    short_setup = @setup.deep_dup
    short_setup["intervals"] = short_setup["intervals"].first(2)
    short_payload = @strategy.sample_payload(short_setup)

    assert @strategy.validate_result(short_setup, short_payload)
    assert_not @strategy.validate_result(short_setup.merge("intervals" => []), { "trials" => [] })

    long_setup = short_setup.merge("intervals" => Array.new(21, 1_000))
    assert_not @strategy.validate_result(long_setup, @strategy.sample_payload(long_setup))
  end

  def trial(outcome, index, rt_ms = 250)
    foreperiod = @setup["intervals"][index]
    case outcome
    when "valid"
      { "signal_onset_ms" => foreperiod, "response_ms" => foreperiod + rt_ms }
    when "miss"
      { "signal_onset_ms" => foreperiod, "response_ms" => nil }
    when "false_start"
      { "signal_onset_ms" => nil, "response_ms" => foreperiod / 2 }
    end
  end

  def result_with(*outcomes)
    { "trials" => outcomes.each_with_index.map { |outcome, index| trial(outcome, index) } }
  end

  test "sample payload has one trial per measured interval" do
    assert_equal 20, @payload["trials"].size
  end

  test "primary metric is the median of server-derived valid reaction times only" do
    result = @strategy.handle_result(@setup, result_with(
      "valid", "miss", "false_start", "valid", "valid",
      *Array.new(15, "miss")
    ))

    assert_equal 250.0, @strategy.primary_metric(result)
  end

  test "secondary metrics count misses and false starts separately" do
    result = @strategy.handle_result(@setup, result_with(
      *Array.new(15, "valid"), "miss", "miss", "false_start", "false_start", "false_start"
    ))

    assert_equal 5.0, @strategy.secondary_metric(result)
    assert_equal 2, result["misses"]
    assert_equal 3, result["false_starts"]
  end

  test "metrics are nil when no valid responses or no trials" do
    result = @strategy.handle_result(@setup, result_with(*Array.new(20, "false_start")))

    assert_nil @strategy.primary_metric(result)
    assert_equal 20.0, @strategy.secondary_metric(result)
    assert_nil @strategy.primary_metric({})
    assert_nil @strategy.secondary_metric({})
  end

  test "analytics exposes median, misses and false starts as separate points" do
    result = @strategy.handle_result(@setup, result_with(
      *Array.new(17, "valid"), "miss", "false_start", "false_start"
    ))

    assert_equal [
      { metric: "median_rt", value: 250.0, unit: "ms" },
      { metric: "misses", value: 1, unit: "count" },
      { metric: "false_starts", value: 2, unit: "count" }
    ], @strategy.analytics_points(result)
  end

  test "analytics series contains reaction times and separate miss and false start markers" do
    result = @strategy.handle_result(@setup, result_with(
      "valid", "miss", "false_start", *Array.new(17, "valid")
    ))
    series = @strategy.analytics_series(result).index_by { |item| item[:metric] }

    assert_equal 18, series.fetch("reaction_time")[:measurements].size
    assert_equal [ { x: 2, value: 1 } ], series.fetch("misses")[:measurements]
    assert_equal [ { x: 3, value: 1 } ], series.fetch("false_starts")[:measurements]
  end

  test "analytics series remains readable for legacy results without outcome fields" do
    legacy = { "trials" => [
      { "correct" => true, "rt_ms" => 280 },
      { "correct" => false, "rt_ms" => nil },
      { "correct" => false, "rt_ms" => 150 }
    ] }
    series = @strategy.analytics_series(legacy).index_by { |item| item[:metric] }

    assert_equal [ { x: 1, value: 280 } ], series.fetch("reaction_time")[:measurements]
    assert_equal [ { x: 2, value: 1 } ], series.fetch("misses")[:measurements]
    assert_equal [ { x: 3, value: 1 } ], series.fetch("false_starts")[:measurements]
  end

  test "chart translations exist for every supported locale" do
    I18n.available_locales.each do |locale|
      %w[chart_title chart_hint chart_median chart_trial chart_miss chart_false_start chart_correct chart_misses chart_false_starts chart_x_axis history_title history_legend history_link history_hint history_time_axis].each do |key|
        value = I18n.t("games.reaction_time.ui.#{key}", locale: locale, value: 250, n: 1)
        assert_not_match(/translation missing/i, value, "#{locale}: #{key}")
      end
    end
  end

  test "false starts are a distinct trial outcome and have no reaction time" do
    result = @strategy.handle_result(@setup, result_with(
      *Array.new(19, "valid"), "false_start"
    ))

    assert_equal :wrong, @strategy.trial_outcome(result["trials"].last)
    assert_equal "false_start", result["trials"].last["outcome"]
    assert_nil result["trials"].last["rt_ms"]
  end

  test "validation rejects wrong trial counts and malformed timing observations" do
    [ 0, 19, 21 ].each do |size|
      payload = { "trials" => Array.new(size) { @payload["trials"].first } }
      assert_not @strategy.validate_result(@setup, payload), "size #{size}"
    end

    bad_trials = [
      { "signal_onset_ms" => nil, "response_ms" => nil },
      { "signal_onset_ms" => 500, "response_ms" => 700 },
      { "signal_onset_ms" => 1_000, "response_ms" => 999 },
      { "signal_onset_ms" => 1_000, "response_ms" => 3_001 },
      { "signal_onset_ms" => "soon", "response_ms" => 1_200 },
      { "signal_onset_ms" => 1_000, "response_ms" => "fast" },
      "text", nil, {}
    ]
    bad_trials.each do |bad|
      payload = @payload.deep_dup
      payload["trials"][0] = bad
      assert_not @strategy.validate_result(@setup, payload), bad.inspect
    end
  end

  test "validation rejects an invalid stored setup" do
    invalid_setup = @setup.deep_dup
    invalid_setup["intervals"][0] = 500
    assert_not @strategy.validate_result(invalid_setup, @payload)
  end

  test "server derives valid, miss and false start outcomes from raw timings" do
    payload = result_with(
      *Array.new(17, "valid"), "miss", "false_start", "false_start"
    )
    score = @strategy.score(@setup, payload).deep_stringify_keys

    assert_equal 1, score["misses"]
    assert_equal 2, score["false_starts"]
    assert_equal [ "miss", "false_start", "false_start" ], score["trials"].last(3).map { |item| item["outcome"] }
    assert_equal [ false, false, false ], score["trials"].last(3).map { |item| item["correct"] }
  end

  test "handle_result drops unknown keys and does not trust client aggregates" do
    raw = @payload.deep_dup.merge("evil" => 1, "misses" => 99, "false_starts" => 99)
    raw["trials"][0]["hack"] = 1
    raw["trials"][0]["rt_ms"] = 1
    result = @strategy.handle_result(@setup, raw)

    assert_not result.key?("evil")
    assert_equal 0, result["misses"]
    assert_equal 0, result["false_starts"]
    assert_not result["trials"][0].key?("hack")
    assert_equal 1, result["format"]
  end
end
