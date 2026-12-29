class Games::ReactionTimeStrategy < Games::BaseStrategy
  PRACTICE_TRIALS = 4
  TRIALS = 20
  FOREPERIOD_RANGE = 1_000..4_000
  RESPONSE_TIMEOUT_MS = 2_000
  MAX_SIGNAL_DELAY_MS = 10_000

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

  # The browser reports raw timing observations only. Outcome and RT are derived.
  def permitted_result_keys = []
  def extra_trial_keys = [ :signal_onset_ms, :response_ms ]

  def sample_payload(setup)
    {
      "trials" => setup["intervals"].each_with_index.map do |interval, index|
        { "signal_onset_ms" => interval, "response_ms" => interval + 250 + index }
      end
    }
  end

  def validate_result(setup, payload)
    intervals = setup["intervals"]
    list = payload["trials"]
    return false unless intervals.is_a?(Array) && intervals.size.between?(1, TRIALS)
    return false unless intervals.all? { |interval| interval.is_a?(Integer) && FOREPERIOD_RANGE.cover?(interval) }
    return false unless list.is_a?(Array) && list.size == intervals.size

    list.each_with_index.all? do |trial, index|
      next false unless trial.is_a?(Hash)

      signal_onset = trial["signal_onset_ms"]
      response = trial["response_ms"]
      foreperiod = intervals[index]

      if signal_onset.nil?
        # No signal was shown: a response during the foreperiod is a false start.
        response.is_a?(Numeric) && response >= 0 && response < foreperiod
      elsif signal_onset.is_a?(Numeric) && signal_onset.between?(foreperiod, foreperiod + MAX_SIGNAL_DELAY_MS)
        # Signal shown: either no response (miss) or a response inside the window.
        response.nil? || (
          response.is_a?(Numeric) &&
          response >= signal_onset &&
          response <= signal_onset + RESPONSE_TIMEOUT_MS
        )
      else
        false
      end
    end
  end

  # Derive outcomes and reaction times from raw timing observations on the server.
  def score(_setup, payload)
    list = payload["trials"].each_with_index.map do |trial, index|
      signal_onset = trial["signal_onset_ms"]
      response = trial["response_ms"]
      outcome =
        if signal_onset.nil?
          "false_start"
        elsif response.nil?
          "miss"
        else
          "valid"
        end

      {
        "outcome" => outcome,
        "rt_ms" => outcome == "valid" ? response - signal_onset : nil,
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
    list = trials(result)
    if list.any? { |trial| trial.key?("outcome") }
      Games::Stats.median(list.select { |trial| trial["outcome"] == "valid" }.map { |trial| trial["rt_ms"] })
    else
      # Keep previously stored reaction_time@1 sessions readable.
      Games::Stats.median(list.select { |trial| trial["correct"] == true }.map { |trial| trial["rt_ms"] })
    end
  end

  # Kept as the legacy single secondary scalar for existing session summaries.
  def secondary_metric(result)
    list = trials(result)
    return if list.empty?

    if list.any? { |trial| trial.key?("outcome") }
      list.count { |trial| %w[miss false_start].include?(trial["outcome"]) }.to_f
    else
      list.count { |trial| trial["correct"] == false && !trial["rt_ms"].nil? }.to_f
    end
  end

  # ADR 0001: expose each session-level scalar as an independent analytics point.
  def analytics_points(result)
    [
      { metric: "median_rt", value: primary_metric(result), unit: "ms" },
      { metric: "misses", value: result["misses"], unit: "count" },
      { metric: "false_starts", value: result["false_starts"], unit: "count" }
    ].reject { |point| point[:value].nil? }
  end

  # Trial-level series use the trial number as x. Event series keep misses and
  # false starts distinct without mixing their counts with reaction-time values.
  def analytics_series(result)
    list = trials(result)
    [
      {
        metric: "reaction_time",
        unit: "ms",
        measurements: list.each_with_index.filter_map do |trial, index|
          { x: index + 1, value: trial["rt_ms"] } if analytics_trial_outcome(trial) == "valid" && trial["rt_ms"].is_a?(Numeric)
        end
      },
      {
        metric: "misses",
        unit: "count",
        measurements: list.each_with_index.filter_map do |trial, index|
          { x: index + 1, value: 1 } if analytics_trial_outcome(trial) == "miss"
        end
      },
      {
        metric: "false_starts",
        unit: "count",
        measurements: list.each_with_index.filter_map do |trial, index|
          { x: index + 1, value: 1 } if analytics_trial_outcome(trial) == "false_start"
        end
      }
    ]
  end

  def trial_outcome(trial)
    case trial["outcome"]
    when "valid" then :correct
    when "miss" then :miss
    when "false_start" then :wrong
    else
      super
    end
  end

  private

  def analytics_trial_outcome(trial)
    return trial["outcome"] if trial["outcome"].present?
    return "valid" if trial["correct"] == true

    trial["rt_ms"].nil? ? "miss" : "false_start"
  end
end
