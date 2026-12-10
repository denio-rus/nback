class Games::ReactionTimeStrategy < Games::BaseStrategy
  PRACTICE_TRIALS = 4
  MEASURED_TRIALS = 20

  # The foreperiod is randomized on demand by the server, once per trial.
  FOREPERIOD_MIN_MS = 1_000
  FOREPERIOD_MAX_MS = 4_000

  # A response after the signal must arrive within this fixed window.
  RESPONSE_TIMEOUT_MS = 2_000

  def category = "vigilance"
  def spec_version = "reaction_time@2"
  def primary_unit = "ms"
  def secondary_unit = "count"

  def setup_game
    {
      "practice_trials" => PRACTICE_TRIALS,
      "measured_trials" => MEASURED_TRIALS,
      "foreperiod_min_ms" => FOREPERIOD_MIN_MS,
      "foreperiod_max_ms" => FOREPERIOD_MAX_MS,
      "response_timeout_ms" => RESPONSE_TIMEOUT_MS
    }
  end

  # Return one foreperiod at a time; never send the future sequence to the browser.
  def next_foreperiod(setup)
    rand(setup.fetch("foreperiod_min_ms")..setup.fetch("foreperiod_max_ms"))
  end

  def permitted_result_keys = []
  def extra_trial_keys = [ :false_start ]

  def sample_payload(setup)
    {
      "trials" => Array.new(setup.fetch("measured_trials")) do |index|
        { "rt_ms" => 300 + index, "false_start" => false }
      end
    }
  end

  # One measured trial is either a valid response, a miss, or a false start.
  # A false start cannot also contain a reaction time.
  def validate_result(setup, payload)
    list = payload["trials"]
    return false unless list.is_a?(Array) && list.size == setup.fetch("measured_trials")

    list.all? do |trial|
      trial.is_a?(Hash) &&
        trial.key?("rt_ms") &&
        trial["false_start"].in?([ true, false ]) &&
        valid_rt?(trial["rt_ms"], setup) &&
        !(trial["false_start"] && !trial["rt_ms"].nil?)
    end
  end

  # The browser reports each trial outcome; aggregate metrics are recalculated here.
  def score(_setup, payload)
    list = payload["trials"].map do |trial|
      rt_ms = trial["rt_ms"]
      false_start = trial["false_start"]

      {
        "rt_ms" => rt_ms,
        "false_start" => false_start,
        "correct" => !rt_ms.nil? && !false_start,
        "phase" => nil
      }
    end

    valid_times = list.filter_map { |trial| trial["rt_ms"] unless trial["false_start"] }

    {
      trials: list,
      median_rt: Games::Stats.median(valid_times),
      misses: list.count { |trial| trial["rt_ms"].nil? && !trial["false_start"] },
      false_starts: list.count { |trial| trial["false_start"] }
    }
  end

  def primary_metric(result) = result["median_rt"]

  def secondary_metric(result) = result["misses"]&.to_f

  def trial_outcome(trial)
    return :wrong if trial["false_start"] == true

    super
  end

  private

  def valid_rt?(value, setup)
    value.nil? || (
      value.is_a?(Numeric) &&
      value.between?(0, setup.fetch("response_timeout_ms"))
    )
  end
end
