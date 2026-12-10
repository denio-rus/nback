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

  test "setup separates practice, measured trials, foreperiod range and response timeout" do
    assert_equal 4, @setup["practice_trials"]
    assert_equal 20, @setup["measured_trials"]
    assert_equal 1_000, @setup["foreperiod_min_ms"]
    assert_equal 4_000, @setup["foreperiod_max_ms"]
    assert_equal 2_000, @setup["response_timeout_ms"]
    assert_not @setup.key?("intervals")
  end

  test "server generates each foreperiod within the configured range" do
    100.times do
      assert_includes 1_000..4_000, @strategy.next_foreperiod(@setup)
    end
  end

  test "sample payload contains only the measured trials and passes validation" do
    assert_equal 20, @payload["trials"].size
    assert @strategy.validate_result(@setup, @payload)
  end

  def trial(rt_ms, false_start: false, correct: nil)
    result = { "rt_ms" => rt_ms, "false_start" => false_start }
    result["correct"] = correct unless correct.nil?
    result
  end

  def result_with(*trials)
    { "trials" => trials.map do |item|
      item.merge("correct" => !item["rt_ms"].nil? && !item["false_start"], "phase" => nil)
    end }
  end

  test "primary metric is the median of valid responses only" do
    payload = {
      "trials" => [
        trial(200), trial(900), trial(300), trial(100),
        trial(nil, false_start: true),
        *Array.new(15) { trial(nil) }
      ]
    }
    result = @strategy.handle_result(@setup, payload)

    assert_equal 250.0, @strategy.primary_metric(result)
  end

  test "score calculates misses and false starts separately" do
    payload = {
      "trials" => [
        trial(300), trial(nil), trial(nil, false_start: true),
        *Array.new(17) { trial(400) }
      ]
    }

    result = @strategy.handle_result(@setup, payload)

    assert_equal 1, result["misses"]
    assert_equal 1, result["false_starts"]
    assert_equal 400.0, result["median_rt"]
    assert_equal 1.0, @strategy.secondary_metric(result)
  end

  test "score recomputes correctness and does not trust the client flag" do
    payload = @payload.deep_dup
    payload["trials"][0]["correct"] = false
    payload["trials"][1]["correct"] = true
    payload["trials"][1]["rt_ms"] = nil

    result = @strategy.handle_result(@setup, payload)

    assert_equal true, result["trials"][0]["correct"]
    assert_equal false, result["trials"][1]["correct"]
    assert_equal 1, result["misses"]
    assert_equal 0, result["false_starts"]
  end

  test "a false start is represented as a wrong trial, not a miss or reaction time" do
    result = @strategy.handle_result(
      @setup,
      { "trials" => [ trial(nil, false_start: true), *Array.new(19) { trial(350) } ] }
    )

    assert_equal :wrong, @strategy.trial_outcome(result["trials"].first)
    assert_equal 1, result["false_starts"]
    assert_equal 0, result["misses"]
    assert_nil result["trials"].first["rt_ms"]
  end

  test "metrics are nil or zero when no measured response is valid" do
    result = @strategy.handle_result(@setup, { "trials" => Array.new(20) { trial(nil) } })

    assert_nil @strategy.primary_metric(result)
    assert_equal 20.0, @strategy.secondary_metric(result)
    assert_equal 0, result["false_starts"]
  end

  test "validation rejects a wrong number of measured trials" do
    [ 0, 19, 21 ].each do |size|
      payload = { "trials" => Array.new(size) { trial(250) } }
      assert_not @strategy.validate_result(@setup, payload), "size #{size}"
    end
  end

  test "validation rejects malformed or inconsistent trials" do
    bad_trials = [
      "text", nil, 10, {},
      Array.new(20) { trial(-1) },
      Array.new(20) { trial(2_001) },
      Array.new(20) { trial("fast") },
      Array.new(20) { trial(250, false_start: "yes") },
      Array.new(20) { trial(250, false_start: true) },
      Array.new(20) { { "rt_ms" => 250 } }
    ]

    bad_trials.each do |trials|
      assert_not @strategy.validate_result(@setup, { "trials" => trials }), trials.inspect
    end
  end

  test "there are no phases" do
    assert_equal [], @strategy.phases
  end
end
