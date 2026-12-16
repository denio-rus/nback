# Chart geometry for the "My trends" pages. The SVG is built in ERB, so the
# helper only turns values into positions.
module InsightsHelper
  CHART_WIDTH = 640
  CHART_HEIGHT = 240
  CHART_PADDING = 24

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

  # The Reaction Time tooltip keeps misses and false starts distinct.
  def point_label(point, strategy)
    value = format_with_unit(point.metric, strategy.primary_unit)

    if strategy.system_name == "reaction_time" && (!point.misses.nil? || !point.false_starts.nil?)
      misses = point.misses.nil? ? "—" : format_with_unit(point.misses, "count")
      false_starts = point.false_starts.nil? ? "—" : format_with_unit(point.false_starts, "count")
      return t("insights.primary_with_two_secondaries", primary: value,
        first_label: t("games.reaction_time.ui.misses_label"),
        first: misses,
        second_label: t("games.reaction_time.ui.false_starts_label"),
        second: false_starts)
    end

    return value if point.metric_secondary.nil? || strategy.secondary_unit.nil?

    t("insights.primary_with_secondary", primary: value, label: t("games.#{strategy.system_name}.ui.secondary_label"),
      secondary: format_with_unit(point.metric_secondary, strategy.secondary_unit))
  end

  def group_summary(group, strategy)
    return t("insights.summary.count", count: group.count) if group.median.nil?

    t("insights.summary.full", count_text: t("insights.summary.count", count: group.count),
      median: format_with_unit(group.median, strategy.primary_unit),
      min: format_number(group.min), max: format_with_unit(group.max, strategy.primary_unit))
  end
end
