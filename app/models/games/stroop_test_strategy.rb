# 80 scored trials: 30 congruent, 30 incongruent, and 20 neutral.
# Colors: red, green, blue, yellow. Every trial asks for the ink color.
class Games::StroopTestStrategy < Games::BaseStrategy
  COLORS = %w[red green blue yellow].freeze
  CONDITIONS = %w[congruent incongruent neutral].freeze
  TRIAL_COUNTS = { "congruent" => 30, "incongruent" => 30, "neutral" => 20 }.freeze
  STIMULUS_DURATION_MS = 2_000
  MAX_RT_MS = STIMULUS_DURATION_MS
  MIN_VALID_TRIALS_FOR_CONTRAST = 10

  def category = "executive"
  def spec_version = "stroop_test@1"
  def primary_unit = "ms"
  def secondary_unit = "count"

  def setup_game
    {
      sequence: build_sequence,
      stimulus_duration: STIMULUS_DURATION_MS
    }
  end

  # The browser reports only the selected color and its reaction time.
  def permitted_result_keys = []
  def extra_trial_keys = [ :answer ]

  def sample_payload(setup)
    {
      "trials" => setup["sequence"].each_with_index.map do |trial, index|
        { "answer" => trial["ink_color"], "rt_ms" => 400 + index }
      end
    }
  end

  def validate_result(setup, payload)
    return false unless valid_setup?(setup)

    sequence = setup["sequence"]
    list = payload["trials"]
    return false unless list.is_a?(Array) && list.size == sequence.size

    list.all? { |trial| trial.is_a?(Hash) && valid_answer?(trial) }
  end

  # Condition and stimulus details always come from the persisted server setup.
  def score(setup, payload)
    scored_trials = payload["trials"].each_with_index.map do |trial, index|
      stimulus = setup["sequence"][index]
      answer = trial["answer"]
      outcome =
        if answer.nil?
          "miss"
        elsif answer == stimulus["ink_color"]
          "correct"
        else
          "incorrect"
        end

      {
        "condition" => stimulus["condition"],
        "word" => stimulus["word"],
        "ink_color" => stimulus["ink_color"],
        "answer" => answer,
        "rt_ms" => trial["rt_ms"],
        "outcome" => outcome,
        "phase" => nil
      }
    end

    metrics = calculate_condition_metrics(scored_trials)
    {
      trials: scored_trials,
      condition_metrics: metrics,
      contrasts: calculate_contrasts(metrics)
    }
  end

  def primary_metric(result)
    Games::Stats.median(trials(result).select { |trial| trial["outcome"] == "correct" }.map { |trial| trial["rt_ms"] })
  end

  def secondary_metric(result)
    list = trials(result)
    list.count { |trial| trial["outcome"] != "correct" }.to_f if list.any?
  end

  def condition_metrics(result)
    result.is_a?(Hash) ? result["condition_metrics"] || {} : {}
  end

  def contrasts(result)
    result.is_a?(Hash) ? result["contrasts"] || {} : {}
  end

  # ADR 0001: expose each condition result and derived contrast as a scalar point.
  def analytics_points(result)
    points = [
      { metric: "median_rt", value: primary_metric(result), unit: "ms" },
      { metric: "errors", value: secondary_metric(result), unit: "count" }
    ]

    condition_metrics(result).each do |condition, metrics|
      points.concat([
        { metric: "#{condition}_trials", value: metrics["trials"], unit: "count" },
        { metric: "#{condition}_median_rt", value: metrics["median_rt"], unit: "ms" },
        { metric: "#{condition}_accuracy", value: metrics["accuracy"], unit: "%" },
        { metric: "#{condition}_correct_responses", value: metrics["correct_responses"], unit: "count" },
        { metric: "#{condition}_incorrect_responses", value: metrics["incorrect_responses"], unit: "count" },
        { metric: "#{condition}_errors", value: metrics["errors"], unit: "count" },
        { metric: "#{condition}_omissions", value: metrics["omissions"], unit: "count" }
      ])
    end

    contrasts(result).each do |metric, value|
      points << { metric: metric, value: value, unit: "ms" }
    end

    points.reject { |point| point[:value].nil? }
  end

  private

  def build_sequence
    congruent = balanced_colors(TRIAL_COUNTS["congruent"]).map do |color|
      { "word" => color, "ink_color" => color, "condition" => "congruent" }
    end

    neutral = balanced_colors(TRIAL_COUNTS["neutral"]).map do |color|
      { "word" => "XXXX", "ink_color" => color, "condition" => "neutral" }
    end

    incongruent = build_incongruent_trials
    trials_by_condition = {
      "congruent" => congruent,
      "incongruent" => incongruent,
      "neutral" => neutral
    }.transform_values { |trials| order_without_adjacent_repeats(trials) }

    condition_sequence = build_condition_sequence
    condition_sequence.map { |condition| trials_by_condition.fetch(condition).shift }
  end

  # Distributes any remainder randomly, so each color count differs by at most one.
  def balanced_colors(count)
    base, remainder = count.divmod(COLORS.size)
    counts = COLORS.index_with { base }
    COLORS.shuffle.first(remainder).each { |color| counts[color] += 1 }
    counts.flat_map { |color, amount| Array.new(amount, color) }.shuffle
  end

  # Each ink color occurs 7 or 8 times; each of its three possible word pairs
  # occurs 2 or 3 times. This gives balanced ink colors and balanced ordered pairs.
  def build_incongruent_trials
    ink_counts = balanced_colors(TRIAL_COUNTS["incongruent"]).tally

    COLORS.flat_map do |ink_color|
      pair_counts = ink_counts.fetch(ink_color) == 8 ? [ 2, 3, 3 ] : [ 2, 2, 3 ]
      (COLORS - [ ink_color ]).shuffle.zip(pair_counts.shuffle).flat_map do |word, amount|
        Array.new(amount) do
          { "word" => word, "ink_color" => ink_color, "condition" => "incongruent" }
        end
      end
    end
  end

  # A randomized cycle schedule preserves the exact condition counts and
  # guarantees that no condition appears more than twice in a row.
  def build_condition_sequence
    cycles = Array.new(20) { CONDITIONS.shuffle }
    extra_cycles = Array.new(10) { %w[congruent incongruent].shuffle }
    (cycles + extra_cycles).flatten
  end

  # Reorder each condition independently. Choosing the largest remaining
  # non-previous group prevents adjacent identical stimuli without retries.
  def order_without_adjacent_repeats(trials)
    groups = trials.group_by { |trial| trial.values_at("word", "ink_color") }
                   .values
    groups.each(&:shuffle!)

    ordered = []
    previous_group = nil

    until groups.empty?
      candidates = groups.reject { |group| group.equal?(previous_group) }
      selected = candidates.max_by do |group|
        [ group.size, rand ]
      end
      raise "cannot order Stroop stimuli without adjacent repeats" unless selected

      ordered << selected.pop
      previous_group = selected
      groups.delete(selected) if selected.empty?
    end

    ordered
  end

  def valid_setup?(setup)
    return false unless setup.is_a?(Hash) && setup["stimulus_duration"] == STIMULUS_DURATION_MS

    sequence = setup["sequence"]
    return false unless sequence.is_a?(Array) && sequence.size == TRIAL_COUNTS.values.sum
    return false unless sequence.all? { |trial| valid_stimulus?(trial) }
    return false unless sequence.map { |trial| trial["condition"] }.tally == TRIAL_COUNTS
    return false unless sequence.each_cons(4).all? do |four|
      four.map { |trial| trial["condition"] }.uniq.size > 1
    end
    return false unless sequence.each_cons(2).all? do |first, second|
      first.values_at("word", "ink_color") != second.values_at("word", "ink_color")
    end

    CONDITIONS.all? do |condition|
      condition_trials = sequence.select { |trial| trial["condition"] == condition }
      ink_counts = COLORS.index_with { |color| condition_trials.count { |trial| trial["ink_color"] == color } }.values
      ink_counts.all?(&:positive?) && ink_counts.max - ink_counts.min <= 1
    end && balanced_incongruent_pairs?(sequence)
  end

  def valid_stimulus?(trial)
    return false unless trial.is_a?(Hash)
    return false unless trial["ink_color"].in?(COLORS)
    return trial["word"] == "XXXX" if trial["condition"] == "neutral"

    return false unless trial["word"].in?(COLORS)

    case trial["condition"]
    when "congruent" then trial["word"] == trial["ink_color"]
    when "incongruent" then trial["word"] != trial["ink_color"]
    else false
    end
  end

  def balanced_incongruent_pairs?(sequence)
    pairs = sequence.select { |trial| trial["condition"] == "incongruent" }
                    .map { |trial| [ trial["word"], trial["ink_color"] ] }.tally
    pairs.size == 12 && pairs.values.all? { |count| count.between?(2, 3) }
  end

  def valid_answer?(trial)
    return false unless trial.key?("answer") && trial.key?("rt_ms")
    return trial["rt_ms"].nil? if trial["answer"].nil?

    trial["answer"].in?(COLORS) &&
      trial["rt_ms"].is_a?(Integer) &&
      trial["rt_ms"].between?(0, MAX_RT_MS)
  end

  def calculate_condition_metrics(scored_trials)
    CONDITIONS.index_with do |condition|
      group = scored_trials.select { |trial| trial["condition"] == condition }
      correct = group.select { |trial| trial["outcome"] == "correct" }
      {
        "trials" => group.size,
        "correct_responses" => correct.size,
        "incorrect_responses" => group.count { |trial| !trial["answer"].nil? && trial["outcome"] == "incorrect" },
        "errors" => group.size - correct.size,
        "omissions" => group.count { |trial| trial["answer"].nil? },
        "accuracy" => group.empty? ? nil : correct.size.fdiv(group.size) * 100,
        "median_rt" => Games::Stats.median(correct.map { |trial| trial["rt_ms"] })
      }
    end
  end

  def calculate_contrasts(metrics)
    medians = metrics.transform_values { |values| values["median_rt"] }
    enough_data = medians.values.all? { |median| median.present? } &&
      CONDITIONS.all? { |condition| metrics[condition]["correct_responses"] >= MIN_VALID_TRIALS_FOR_CONTRAST }

    {
      "stroop_interference_ms" => enough_data ? medians["incongruent"] - medians["neutral"] : nil,
      "stroop_facilitation_ms" => enough_data ? medians["neutral"] - medians["congruent"] : nil,
      "stroop_effect_ms" => enough_data ? medians["incongruent"] - medians["congruent"] : nil
    }
  end
end
