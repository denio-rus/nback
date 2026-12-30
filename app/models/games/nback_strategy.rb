# N=2-back with a controlled 50-stimulus sequence and signal-detection metrics.
class Games::NbackStrategy < Games::BaseStrategy
  N = 2
  STEPS = 50
  TARGET_COUNT_RANGE = (12..14).freeze
  DIGITS = (1..9).to_a.freeze
  STIMULUS_DURATION_MS = 1_500

  def category = "memory"
  def spec_version = "nback@1"
  def primary_unit = "%"
  def secondary_unit = "%"

  def setup_game(seed: nil)
    random = seed.nil? ? Random.new : Random.new(seed)
    {
      sequence: build_sequence(random),
      n: N,
      stimulus_duration: STIMULUS_DURATION_MS
    }
  end

  # The browser reports only whether Match was pressed for each stimulus.
  def permitted_result_keys = []
  def extra_trial_keys = [ :pressed ]

  def sample_payload(setup)
    { "trials" => setup["sequence"].each_index.map { { "pressed" => false } } }
  end

  def validate_result(setup, payload)
    return false unless valid_setup?(setup)

    list = payload["trials"]
    list.is_a?(Array) && list.size == STEPS &&
      list.all? { |trial| trial.is_a?(Hash) && trial["rt_ms"].nil? && [ true, false ].include?(trial["pressed"]) }
  end

  # Target status and all outcomes are derived from the persisted sequence.
  def score(setup, payload)
    scored_trials = payload["trials"].each_with_index.map do |trial, index|
      target = target?(setup["sequence"], index)
      outcome = if target
        trial["pressed"] ? "hit" : "miss"
      else
        trial["pressed"] ? "false_alarm" : "correct_rejection"
      end
      {
        "rt_ms" => nil,
        "outcome" => outcome,
        "phase" => nil,
        "pressed" => trial["pressed"],
        "target" => target
      }
    end

    { trials: scored_trials, metrics: calculate_metrics(scored_trials) }
  end

  def primary_metric(result) = result_metrics(result)["hit_rate"]
  def secondary_metric(result) = result_metrics(result)["false_alarm_rate"]

  def result_metrics(result)
    result.is_a?(Hash) ? result["metrics"] || {} : {}
  end

  # ADR 0001: expose rates, event counts, and their denominators as session points.
  def analytics_points(result)
    metrics = result_metrics(result)
    [
      { metric: "hit_rate", value: metrics["hit_rate"], unit: "%" },
      { metric: "false_alarm_rate", value: metrics["false_alarm_rate"], unit: "%" },
      { metric: "hits", value: metrics["hits"], unit: "count" },
      { metric: "misses", value: metrics["misses"], unit: "count" },
      { metric: "false_alarms", value: metrics["false_alarms"], unit: "count" },
      { metric: "target_trials", value: metrics["target_trials"], unit: "count" },
      { metric: "non_target_trials", value: metrics["non_target_trials"], unit: "count" }
    ].reject { |point| point[:value].nil? }
  end

  private

  def build_sequence(random)
    target_count = random.rand(TARGET_COUNT_RANGE)
    target_positions = (N...STEPS).to_a.sample(target_count, random: random)
    sequence = []

    STEPS.times do |index|
      if target_positions.include?(index)
        sequence << sequence[index - N]
      else
        candidates = DIGITS - (index >= N ? [ sequence[index - N] ] : [])
        candidates -= [ sequence[index - 1] ] if index.positive? && candidates.size > 1
        sequence << candidates.sample(random: random)
      end
    end

    sequence
  end

  def valid_setup?(setup)
    return false unless setup.is_a?(Hash)
    return false unless setup["n"] == N && setup["stimulus_duration"] == STIMULUS_DURATION_MS

    sequence = setup["sequence"]
    return false unless sequence.is_a?(Array) && sequence.size == STEPS
    return false unless sequence.all? { |digit| digit.is_a?(Integer) && DIGITS.include?(digit) }

    TARGET_COUNT_RANGE.cover?(sequence.each_index.count { |index| target?(sequence, index) })
  end

  def target?(sequence, index)
    index >= N && sequence[index] == sequence[index - N]
  end

  def calculate_metrics(scored_trials)
    targets = scored_trials.select { |trial| trial["target"] }
    non_targets = scored_trials.reject { |trial| trial["target"] }
    hits = targets.count { |trial| trial["outcome"] == "hit" }
    misses = targets.size - hits
    false_alarms = non_targets.count { |trial| trial["outcome"] == "false_alarm" }

    {
      "target_trials" => targets.size,
      "non_target_trials" => non_targets.size,
      "hits" => hits,
      "misses" => misses,
      "false_alarms" => false_alarms,
      "hit_rate" => percentage(hits, targets.size),
      "false_alarm_rate" => percentage(false_alarms, non_targets.size)
    }
  end

  def percentage(numerator, denominator)
    denominator.zero? ? nil : (numerator.fdiv(denominator) * 100).round(1)
  end
end
