require "test_helper"

class Games::NbackStrategyTest < ActiveSupport::TestCase
  setup do
    @strategy = Games::NbackStrategy.new
    @setup = JSON.parse(@strategy.setup_game(seed: 123).to_json)
    @payload = @strategy.sample_payload(@setup)
  end

  FIXED_SEQUENCE = begin
    targets = (2..13).to_a
    sequence = [ 1, 2 ]
    (2...50).each do |index|
      sequence << if targets.include?(index)
        sequence[index - 2]
      else
        (sequence[index - 2] % 9) + 1
      end
    end
    sequence.freeze
  end
  FIXED_SETUP = {
    "sequence" => FIXED_SEQUENCE,
    "n" => 2,
    "stimulus_duration" => 1_500
  }.freeze

  def answers(*pressed)
    { "trials" => pressed.map { |flag| { "pressed" => flag } } }
  end

  test "metadata follows the strategy contract" do
    assert_equal "memory", @strategy.category
    assert_equal "nback@1", @strategy.spec_version
    assert_equal "%", @strategy.primary_unit
    assert_equal "%", @strategy.secondary_unit
  end

  test "setup contains 50 digits with 12 to 14 targets" do
    sequence = @setup.fetch("sequence")
    targets = sequence.each_index.count { |index| index >= 2 && sequence[index] == sequence[index - 2] }

    assert_equal 50, sequence.size
    assert(sequence.all? { |digit| (1..9).cover?(digit) })
    assert_equal 2, @setup["n"]
    assert_equal 1_500, @setup["stimulus_duration"]
    assert_includes 12..14, targets
    assert_not @strategy.send(:target?, sequence, 0)
    assert_not @strategy.send(:target?, sequence, 1)
  end

  test "target count varies between 12 and 14 across generated setups" do
    counts = (1..100).map do |seed|
      sequence = @strategy.setup_game(seed: seed).fetch(:sequence)
      sequence.each_index.count { |index| index >= 2 && sequence[index] == sequence[index - 2] }
    end

    assert counts.all? { |count| (12..14).cover?(count) }
    assert_operator counts.uniq.size, :>, 1
  end

  test "the sequence generator is deterministic for a supplied seed" do
    assert_equal @strategy.setup_game(seed: 987), @strategy.setup_game(seed: 987)
    assert_not_equal @strategy.setup_game(seed: 987), @strategy.setup_game(seed: 988)
  end

  test "sample payload contains one response for every stimulus and passes validation" do
    assert_equal 50, @payload["trials"].size
    assert @strategy.validate_result(@setup, @payload)
  end

  test "server classifies targets only by equality with the digit two positions earlier" do
    sequence = FIXED_SETUP.fetch("sequence")
    sequence.each_index do |index|
      expected = index >= 2 && sequence[index] == sequence[index - 2]
      scored = @strategy.score(FIXED_SETUP, answers(*Array.new(50, false)))[:trials][index]

      assert_equal expected, scored["target"], "stimulus #{index + 1}"
    end
  end

  test "score calculates hit rate, false alarm rate, misses and false alarms with their own denominators" do
    pressed = Array.new(50, false)
    pressed[2] = true  # One hit.
    pressed[3] = false # One miss.
    pressed[14] = true # One false alarm.

    result = @strategy.handle_result(FIXED_SETUP, answers(*pressed))
    metrics = @strategy.result_metrics(result)

    assert_equal 12, metrics["target_trials"]
    assert_equal 38, metrics["non_target_trials"]
    assert_equal 1, metrics["hits"]
    assert_equal 11, metrics["misses"]
    assert_equal 1, metrics["false_alarms"]
    assert_in_delta 8.3, metrics["hit_rate"], 0.05
    assert_in_delta 2.6, metrics["false_alarm_rate"], 0.05
    assert_equal metrics["hit_rate"], @strategy.primary_metric(result)
    assert_equal metrics["false_alarm_rate"], @strategy.secondary_metric(result)
  end

  test "all non-target omissions are correct rejections and all target omissions are misses" do
    result = @strategy.handle_result(FIXED_SETUP, answers(*Array.new(50, false)))
    metrics = @strategy.result_metrics(result)

    assert_equal 0, metrics["hits"]
    assert_equal 12, metrics["misses"]
    assert_equal 0, metrics["false_alarms"]
    assert_equal 0.0, metrics["hit_rate"]
    assert_equal 0.0, metrics["false_alarm_rate"]
    assert_equal :miss, @strategy.trial_outcome(result["trials"][2])
    assert_equal :correct, @strategy.trial_outcome(result["trials"][14])
  end

  test "a response to a non-target is a false alarm and a wrong trial" do
    pressed = Array.new(50, false)
    pressed[14] = true
    result = @strategy.handle_result(FIXED_SETUP, answers(*pressed))

    assert_equal :wrong, @strategy.trial_outcome(result["trials"][14])
    assert_equal 1, @strategy.result_metrics(result)["false_alarms"]
  end

  test "client-supplied outcomes and aggregate metrics cannot change server scoring" do
    raw = answers(*Array.new(50, true)).merge(
      "metrics" => { "hit_rate" => 0, "false_alarm_rate" => 0 },
      "hit_rate" => 0,
      "false_alarms" => 0
    )
    raw["trials"].each { |trial| trial["outcome"] = "miss" }

    result = @strategy.handle_result(FIXED_SETUP, raw)
    metrics = @strategy.result_metrics(result)

    assert_equal 12, metrics["hits"]
    assert_equal 38, metrics["false_alarms"]
    assert_equal 100.0, metrics["hit_rate"]
    assert_equal 100.0, metrics["false_alarm_rate"]
    assert_equal %w[format metrics trials], result.keys.sort
  end

  test "analytics points expose rates, event counts and denominators" do
    result = @strategy.handle_result(FIXED_SETUP, @payload)
    points = @strategy.analytics_points(result)

    assert_equal %w[false_alarm_rate false_alarms hit_rate hits misses non_target_trials target_trials],
      points.map { |point| point[:metric] }.sort
  end

  test "validation rejects malformed or tampered setup" do
    invalid_setups = [
      FIXED_SETUP.merge("n" => 3),
      FIXED_SETUP.merge("stimulus_duration" => 100),
      FIXED_SETUP.merge("sequence" => FIXED_SEQUENCE.first(49)),
      FIXED_SETUP.merge("sequence" => Array.new(50, 1)),
      FIXED_SETUP.merge("sequence" => Array.new(50) { |index| (index % 9) + 1 }),
      FIXED_SETUP.merge("sequence" => FIXED_SEQUENCE.first(49) + [ 10 ])
    ]

    invalid_setups.each do |setup|
      assert_not @strategy.validate_result(setup, answers(*Array.new(50, false)))
    end
  end

  test "validation rejects a wrong number of responses" do
    [ 0, 2, 49, 51 ].each do |size|
      assert_not @strategy.validate_result(FIXED_SETUP, answers(*Array.new(size, false))), "size #{size}"
    end
  end

  test "validation rejects malformed response values" do
    [ nil, "yes", 1, 0 ].each do |value|
      payload = answers(*Array.new(50, false))
      payload["trials"][0]["pressed"] = value
      assert_not @strategy.validate_result(FIXED_SETUP, payload), value.inspect
    end
  end

  test "zero denominators produce nil rates" do
    assert_nil @strategy.send(:percentage, 0, 0)
  end
end
