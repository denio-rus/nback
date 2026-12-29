# Chart geometry for the "My trends" pages. The SVG is built in ERB, so the
# helper only turns values into positions.
module InsightsHelper
  CHART_WIDTH = 640
  CHART_HEIGHT = 240
  CHART_PADDING = 24

  # Positions of the values along an axis of the given size, in the same order.
  # The smallest value is at 0 (plus padding), the largest at size (minus
  # padding). One value, or equal values, are put in the middle instead of
  # dividing by zero. nil stays nil. invert: true puts larger values at 0, which
  # is what a vertical axis needs because SVG counts y from the top.
  def chart_scale(values, size, padding: 0, invert: false)
    numbers = values.compact
    return values.map { nil } if numbers.empty?

    low, high = numbers.minmax
    span = size - 2.0 * padding
    values.map do |value|
      next if value.nil?

      share = high == low ? 0.5 : (value - low).to_f / (high - low)
      share = 1 - share if invert
      (padding + share * span).round(1)
    end
  end

  def format_insight_value(value, unit)
    formatted = number_with_precision(value, precision: 1, strip_insignificant_zeros: true)
    unit == "count" ? formatted : "#{formatted} #{t("insights.units.#{unit}")}"
  end

  def format_chart_time(time)
    time.in_time_zone.strftime("%Y-%m-%d %H:%M")
  end

  # The Reaction Time tooltip keeps misses and false starts distinct.
  def point_label(point, strategy)
    value = format_insight_value(point.metric, strategy.primary_unit)

    if strategy.system_name == "reaction_time" && (!point.misses.nil? || !point.false_starts.nil?)
      misses = point.misses.nil? ? "—" : format_insight_value(point.misses, "count")
      false_starts = point.false_starts.nil? ? "—" : format_insight_value(point.false_starts, "count")
      return t("insights.primary_with_two_secondaries", primary: value,
        first_label: t("games.reaction_time.ui.misses_label"),
        first: misses,
        second_label: t("games.reaction_time.ui.false_starts_label"),
        second: false_starts)
    end

    return value if point.metric_secondary.nil? || strategy.secondary_unit.nil?

    t("insights.primary_with_secondary", primary: value, label: t("games.#{strategy.system_name}.ui.secondary_label"),
      secondary: format_insight_value(point.metric_secondary, strategy.secondary_unit))
  end

  # Include the recorded Check-in in the point's accessible tooltip; the linked
  # session page remains the place for the complete breakdown.
  def point_check_in_label(point)
    return unless point.noted?

    details = []
    details << t("game_sessions.show.check_in_sleep", hours: format_number(point.sleep_hours)) if point.sleep_hours
    if point.day_phase
      details << t("game_sessions.show.check_in_day_phase", phase: t("check_ins.day_phases.#{point.day_phase}"))
    end
    flags = point.flags.select { |_key, value| value == true }.keys.map { |key| t("check_ins.flags.#{key}") }
    details << t("game_sessions.show.check_in_flags", flags: flags.join(", ")) if flags.any?
    [ t("game_sessions.show.check_in"), *details ].join(": ")
  end

  # "Play-throughs: 5, median 302 ms, range 300 to 304 ms"; with fewer than
  # Insights::MIN_POINTS points only the count.
  def group_summary(group, strategy)
    return t("insights.summary.count", count: group.count) if group.median.nil?

    t("insights.summary.full", count_text: t("insights.summary.count", count: group.count),
      median: format_insight_value(group.median, strategy.primary_unit),
      min: number_with_precision(group.min, precision: 1, strip_insignificant_zeros: true),
      max: format_insight_value(group.max, strategy.primary_unit))
  end
end
