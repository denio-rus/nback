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

  def trial(outcome, rt_ms = nil)
    { "outcome" => outcome, "rt_ms" => rt_ms }
  end

  def result_with(*trials)
    { "trials" => trials }
  end

  test "sample payload has one trial per measured interval" do
    assert_equal 20, @payload["trials"].size
  end

  test "primary metric is the median of valid responses only" do
    result = @strategy.handle_result(@setup, result_with(
      trial("valid", 200), trial("miss"), trial("false_start"), trial("valid", 300), trial("valid", 900),
      *Array.new(10) { trial("miss") }, *Array.new(5) { trial("false_start") }
    ))

    assert_equal 300.0, @strategy.primary_metric(result)
  end

  test "secondary metric counts both error types for legacy summaries" do
    result = @strategy.handle_result(@setup, result_with(
      *Array.new(15) { trial("valid", 250) },
      trial("miss"), trial("miss"), trial("false_start"), trial("false_start"), trial("false_start")
    ))

    assert_equal 5.0, @strategy.secondary_metric(result)
    assert_equal 2, result["misses"]
    assert_equal 3, result["false_starts"]
  end

  test "metrics are nil when no valid responses or no trials" do
    result = @strategy.handle_result(@setup, result_with(*Array.new(20) { trial("false_start") }))

    assert_nil @strategy.primary_metric(result)
    assert_equal 20.0, @strategy.secondary_metric(result)
    assert_nil @strategy.primary_metric({})
    assert_nil @strategy.secondary_metric({})
  end

  test "analytics exposes median, misses and false starts as separate points" do
    result = @strategy.handle_result(@setup, result_with(
      *Array.new(17) { trial("valid", 250) },
      trial("miss"), trial("false_start"), trial("false_start")
    ))

    assert_equal [
      { metric: "median_rt", value: 250.0, unit: "ms" },
      { metric: "misses", value: 1, unit: "count" },
      { metric: "false_starts", value: 2, unit: "count" }
    ], @strategy.analytics_points(result)
  end

  test "false starts are a distinct trial outcome" do
    result = @strategy.handle_result(@setup, result_with(
      *Array.new(19) { trial("valid", 250) }, trial("false_start")
    ))

    assert_equal :wrong, @strategy.trial_outcome(result["trials"].last)
    assert_equal "false_start", result["trials"].last["outcome"]
    assert_nil result["trials"].last["rt_ms"]
  end

  test "validation rejects wrong trial counts and malformed outcomes" do
    [ 0, 19, 21 ].each do |size|
      payload = { "trials" => Array.new(size) { trial("valid", 250) } }
      assert_not @strategy.validate_result(@setup, payload), "size #{size}"
    end

    bad_trials = [
      trial("valid"), trial("valid", 0), trial("valid", 2_001),
      trial("miss", 100), trial("false_start", 100),
      trial("unknown"), trial("miss", "fast"), "text", nil, {}
    ]
    bad_trials.each do |bad|
      payload = { "trials" => Array.new(20) { trial("valid", 250) } }
      payload["trials"][0] = bad
      assert_not @strategy.validate_result(@setup, payload), bad.inspect
    end
  end

  test "validation rejects an invalid setup" do
    invalid_setup = @setup.merge("intervals" => [ 1_000 ])
    assert_not @strategy.validate_result(invalid_setup, @payload)
  end

  test "score normalizes trials and derives counters from per-trial outcomes" do
    payload = result_with(
      *Array.new(17) { trial("valid", 250) },
      trial("miss"), trial("false_start"), trial("false_start")
    )
    score = @strategy.score(@setup, payload).deep_stringify_keys

    assert_equal 1, score["misses"]
    assert_equal 2, score["false_starts"]
    assert_equal [ "valid", "miss", "false_start" ], score["trials"].last(3).map { |item| item["outcome"] }
    assert_equal [ true, false, false ], score["trials"].last(3).map { |item| item["correct"] }
  end

  test "handle_result drops unknown keys" do
    raw = @payload.deep_dup.merge("evil" => 1, "misses" => 99, "false_starts" => 99)
    raw["trials"][0]["hack"] = 1
    result = @strategy.handle_result(@setup, raw)

    assert_not result.key?("evil")
    assert_not result.key?("misses") || result["misses"] == 0
    assert_not result.key?("false_starts") || result["false_starts"] == 0
    assert_not result["trials"][0].key?("hack")
    assert_equal 1, result["format"]
  end
end
