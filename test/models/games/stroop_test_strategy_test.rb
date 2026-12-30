require "test_helper"

class Games::StroopTestStrategyTest < ActiveSupport::TestCase
  setup do
    @strategy = Games::StroopTestStrategy.new
    @setup = JSON.parse(@strategy.setup_game.to_json)
    @payload = @strategy.sample_payload(@setup)
  end

  test "metadata follows the MVP contract without changing the strategy version" do
    assert_equal "executive", @strategy.category
    assert_equal "stroop_test@1", @strategy.spec_version
    assert_equal "ms", @strategy.primary_unit
    assert_equal "count", @strategy.secondary_unit
  end

  test "setup has exactly 30 congruent, 30 incongruent and 20 neutral trials" do
    sequence = @setup["sequence"]

    assert_equal 80, sequence.size
    assert_equal({ "congruent" => 30, "incongruent" => 30, "neutral" => 20 },
      sequence.map { |trial| trial["condition"] }.tally)
    assert(sequence.all? { |trial| trial.keys.sort == %w[condition ink_color word] })
  end

  test "ink colors are balanced within each condition" do
    @setup["sequence"].group_by { |trial| trial["condition"] }.each do |condition, group|
      counts = group.map { |trial| trial["ink_color"] }.tally.values
      assert_operator counts.max - counts.min, :<=, 1, condition
    end
  end

  test "incongruent ordered word and ink pairs occur two or three times each" do
    pairs = @setup["sequence"].select { |trial| trial["condition"] == "incongruent" }
                    .map { |trial| [ trial["word"], trial["ink_color"] ] }.tally

    assert_equal 12, pairs.size
    assert(pairs.values.all? { |count| count.between?(2, 3) })
  end

  test "neutral stimuli are XXXX in one of the four ink colors" do
    neutral = @setup["sequence"].select { |trial| trial["condition"] == "neutral" }

    assert(neutral.all? { |trial| trial["word"] == "XXXX" && Games::StroopTestStrategy::COLORS.include?(trial["ink_color"]) })
  end

  test "sequence avoids long condition runs and immediately repeated stimuli" do
    sequence = @setup["sequence"]

    sequence.each_cons(4) do |four|
      assert_operator four.map { |trial| trial["condition"] }.uniq.size, :>, 1
    end
    sequence.each_cons(2) do |first, second|
      refute_equal first.values_at("word", "ink_color"), second.values_at("word", "ink_color")
    end
  end

  test "many generated sequences preserve all ordering constraints" do
    200.times do
      setup = JSON.parse(@strategy.setup_game.to_json)
      sequence = setup["sequence"]

      assert_equal 80, sequence.size
      assert_equal Games::StroopTestStrategy::TRIAL_COUNTS,
        sequence.map { |trial| trial["condition"] }.tally
      sequence.each_cons(2) do |first, second|
        refute_equal first.values_at("word", "ink_color"), second.values_at("word", "ink_color")
      end
      sequence.each_cons(4) do |four|
        assert_operator four.map { |trial| trial["condition"] }.uniq.size, :>, 1
      end
      assert @strategy.validate_result(setup, @strategy.sample_payload(setup))
    end
  end

  test "validation rejects four consecutive trials from the same condition" do
    invalid_setup = @setup.deep_dup
    selected = invalid_setup["sequence"].select { |trial| trial["condition"] == "congruent" }
      .uniq { |trial| trial["ink_color"] }.first(4)
    selected_ids = selected.map(&:object_id)
    remaining = invalid_setup["sequence"].reject { |trial| selected_ids.include?(trial.object_id) }
    selected.rotate! while remaining.first &&
      selected.last.values_at("word", "ink_color") == remaining.first.values_at("word", "ink_color")
    invalid_setup["sequence"] = selected + remaining

    assert_not @strategy.validate_result(invalid_setup, @payload)
  end

  test "sample payload passes validation and sends one answer per stimulus" do
    assert @strategy.validate_result(@setup, @payload)
    assert_equal 80, @payload["trials"].size
    assert(@payload["trials"].all? { |trial| trial.keys.sort == %w[answer rt_ms] })
  end

  test "server derives condition, stimulus and correctness from stored setup" do
    raw = @payload.deep_dup
    raw["trials"][0]["answer"] = "red"
    raw["trials"][0]["outcome"] = "incorrect"
    raw["trials"][0]["condition"] = "neutral"
    result = @strategy.handle_result(@setup, raw)
    stimulus = @setup["sequence"][0]
    scored = result["trials"][0]

    assert_equal stimulus["condition"], scored["condition"]
    assert_equal stimulus["word"], scored["word"]
    assert_equal stimulus["ink_color"], scored["ink_color"]
    assert_equal("red" == stimulus["ink_color"], scored["outcome"] === "correct")
    refute scored.key?("client_condition")
  end

  test "score keeps wrong answers and omissions distinct" do
    raw = @payload.deep_dup
    raw["trials"][0]["answer"] = Games::StroopTestStrategy::COLORS.find { |color| color != @setup["sequence"][0]["ink_color"] }
    raw["trials"][1] = { "answer" => nil, "rt_ms" => nil }
    result = @strategy.handle_result(@setup, raw)

    assert_equal false, result["trials"][0]["outcome"] === "correct"
    assert_not_nil result["trials"][0]["rt_ms"]
    assert_equal false, result["trials"][1]["outcome"]
    assert_nil result["trials"][1]["rt_ms"]
    assert_nil result["trials"][1]["answer"]
    assert_equal 1, result["condition_metrics"].values.sum { |metrics| metrics["incorrect_responses"] }
    assert_equal 1, result["condition_metrics"].values.sum { |metrics| metrics["omissions"] }
  end

  test "condition medians, counts, accuracy and contrasts are calculated separately" do
    result = @strategy.handle_result(@setup, payload_with_ten_correct_per_condition)

    metrics = result["condition_metrics"]
    assert_equal [ 30, 30, 20 ], %w[congruent incongruent neutral].map { |key| metrics[key]["trials"] }
    assert_equal [ 10, 10, 10 ], %w[congruent incongruent neutral].map { |key| metrics[key]["correct_responses"] }
    assert_equal [ 20, 20, 10 ], %w[congruent incongruent neutral].map { |key| metrics[key]["errors"] }
    assert_equal [ 20, 20, 10 ], %w[congruent incongruent neutral].map { |key| metrics[key]["omissions"] }
    assert_equal [ 300.0, 500.0, 400.0 ], %w[congruent incongruent neutral].map { |key| metrics[key]["median_rt"] }
    assert_in_delta 100.0 / 3, metrics["congruent"]["accuracy"], 0.001
    assert_equal({
      "stroop_interference_ms" => 100.0,
      "stroop_facilitation_ms" => 100.0,
      "stroop_effect_ms" => 200.0
    }, result["contrasts"])
  end

  test "contrasts are nil when any condition has fewer than ten correct responses" do
    raw = payload_with_ten_correct_per_condition
    raw["trials"].each_with_index do |trial, index|
      next unless @setup["sequence"][index]["condition"] == "neutral"
      trial["answer"] = nil
      trial["rt_ms"] = nil
      break
    end
    # Keep only nine correct neutral responses.
    result = @strategy.handle_result(@setup, raw)

    assert_nil result["contrasts"]["stroop_interference_ms"]
    assert_nil result["contrasts"]["stroop_facilitation_ms"]
    assert_nil result["contrasts"]["stroop_effect_ms"]
  end

  test "primary metric is the median of all correct responses and secondary is total errors" do
    result = @strategy.handle_result(@setup, payload_with_ten_correct_per_condition)

    assert_equal 400.0, @strategy.primary_metric(result)
    assert_equal 50.0, @strategy.secondary_metric(result)
  end

  test "analytics points expose condition metrics and contrasts" do
    result = @strategy.handle_result(@setup, payload_with_ten_correct_per_condition)
    points = @strategy.analytics_points(result).index_by { |point| point[:metric] }

    assert_equal({ metric: "congruent_median_rt", value: 300.0, unit: "ms" }, points["congruent_median_rt"])
    assert_equal({ metric: "neutral_accuracy", value: 50.0, unit: "%" }, points["neutral_accuracy"])
    assert_equal({ metric: "neutral_trials", value: 20, unit: "count" }, points["neutral_trials"])
    assert_equal({ metric: "stroop_effect_ms", value: 200.0, unit: "ms" }, points["stroop_effect_ms"])
  end

  test "validation rejects wrong trial counts, malformed answers and invalid setup" do
    [ 0, 79, 81 ].each do |size|
      assert_not @strategy.validate_result(@setup, { "trials" => Array.new(size) { { "answer" => "red", "rt_ms" => 400 } } })
    end

    bad_trials = [
      { "answer" => "purple", "rt_ms" => 400 },
      { "answer" => "red", "rt_ms" => -1 },
      { "answer" => "red", "rt_ms" => 2_001 },
      { "answer" => "red", "rt_ms" => "fast" },
      { "answer" => nil, "rt_ms" => 400 },
      { "answer" => "red", "rt_ms" => nil },
      {}
    ]
    bad_trials.each do |bad|
      payload = @payload.deep_dup
      payload["trials"][0] = bad
      assert_not @strategy.validate_result(@setup, payload), bad.inspect
    end

    invalid_setup = @setup.deep_dup
    invalid_setup["sequence"][0]["condition"] = "invalid"
    assert_not @strategy.validate_result(invalid_setup, @payload)

    repeated_setup = @setup.deep_dup
    repeated_setup["sequence"][1] = repeated_setup["sequence"][0].deep_dup
    assert_not @strategy.validate_result(repeated_setup, @payload)
  end

  test "handle_result drops unknown keys and client-calculated fields" do
    raw = @payload.deep_dup.merge("evil" => 1, "condition_metrics" => {}, "contrasts" => {})
    raw["trials"][0]["hack"] = 1
    result = @strategy.handle_result(@setup, raw)

    assert_equal %w[condition_metrics contrasts format trials], result.keys.sort
    assert_not result["trials"][0].key?("hack")
  end

  private

  def payload_with_ten_correct_per_condition
    seen = Hash.new(0)
    {
      "trials" => @setup["sequence"].map do |stimulus|
        condition = stimulus["condition"]
        index = seen[condition]
        seen[condition] += 1
        if index < 10
          rt = { "congruent" => 300, "incongruent" => 500, "neutral" => 400 }.fetch(condition)
          { "answer" => stimulus["ink_color"], "rt_ms" => rt }
        else
          { "answer" => nil, "rt_ms" => nil }
        end
      end
    }
  end
end
