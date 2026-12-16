class Games::ReactionTimeStrategy < Games::BaseStrategy
  PRACTICE_TRIALS = 4
  TRIALS = 20
  FOREPERIOD_RANGE = 1_000..4_000
  RESPONSE_TIMEOUT_MS = 2_000

  def category = "vigilance"
  def spec_version = "reaction_time@2"
  def primary_unit = "ms"
  def secondary_unit = "count"

  def setup_game
    {
      practice_intervals: Array.new(PRACTICE_TRIALS) { rand(FOREPERIOD_RANGE) },
      intervals: Array.new(TRIALS) { rand(FOREPERIOD_RANGE) }
    }
  end

  # Only per-trial outcomes and reaction times are accepted from the browser.
  def permitted_result_keys = []
  def extra_trial_keys = [ :outcome ]

  def sample_payload(setup)
    {
      "trials" => Array.new(setup["intervals"].size) do |index|
        { "outcome" => "valid", "rt_ms" => 250 + index }
      end
    }
  end

  def validate_result(setup, payload)
    intervals = setup["intervals"]
    list = payload["trials"]
    return false unless intervals.is_a?(Array) && intervals.size == TRIALS
    return false unless list.is_a?(Array) && list.size == intervals.size

    list.all? do |trial|
      next false unless trial.is_a?(Hash)

      case trial["outcome"]
      when "valid"
        valid_rt?(trial["rt_ms"])
      when "miss", "false_start"
        trial["rt_ms"].nil?
      else
        false
      end
    end
  end

  # Outcome counters and correctness are always derived on the server from the
  # submitted per-trial outcome; aggregate values are never accepted.
  def score(_setup, payload)
    list = payload["trials"].map do |trial|
      outcome = trial["outcome"]
      {
        "outcome" => outcome,
        "rt_ms" => outcome == "valid" ? trial["rt_ms"] : nil,
        "correct" => outcome == "valid",
        "phase" => nil
      }
    end

    {
      trials: list,
      misses: list.count { |trial| trial["outcome"] == "miss" },
      false_starts: list.count { |trial| trial["outcome"] == "false_start" }
    }
  end

  def primary_metric(result)
    Games::Stats.median(
      trials(result).select { |trial| trial["outcome"] == "valid" }.map { |trial| trial["rt_ms"] }
    )
  end

  # Kept as the legacy single secondary scalar for existing session summaries.
  def secondary_metric(result)
    list = trials(result)
    return if list.empty?

    list.count { |trial| %w[miss false_start].include?(trial["outcome"]) }.to_f
  end

  # ADR 0001: expose each session-level scalar as an independent analytics point.
  def analytics_points(result)
    [
      { metric: "median_rt", value: primary_metric(result), unit: "ms" },
      { metric: "misses", value: result["misses"], unit: "count" },
      { metric: "false_starts", value: result["false_starts"], unit: "count" }
    ].reject { |point| point[:value].nil? }
  end

  def trial_outcome(trial)
    case trial["outcome"]
    when "valid" then :correct
    when "miss" then :miss
    when "false_start" then :wrong
    end
  end

  private

  def valid_rt?(value)
    value.is_a?(Numeric) && value.between?(1, RESPONSE_TIMEOUT_MS)
  end
end
