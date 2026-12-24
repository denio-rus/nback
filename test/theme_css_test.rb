require "test_helper"

class ThemeCssTest < ActiveSupport::TestCase
  CSS = Rails.root.join("app/assets/tailwind/application.css").read
  ROLES = %w[surface surface-raised ink ink-muted line accent accent-ink danger success].freeze
  STIMULI = %w[stimulus-red stimulus-green stimulus-blue stimulus-yellow].freeze

  def theme_block(theme)
    CSS[/\[data-theme="#{theme}"\]\s*\{(.*?)\}/m, 1]
  end

  def palette_block(palette, dark: false)
    selector = dark ? %Q(html[data-theme="dark"][data-palette="#{palette}"]) : %Q(html[data-palette="#{palette}"])
    CSS[ /#{Regexp.escape(selector)}\s*\{(.*?)\}/m, 1 ]
  end

  def theme_theme_block = CSS[/@theme inline\s*\{(.*?)\n\}/m, 1]

  test "every role is exposed to utilities through @theme inline" do
    block = theme_theme_block
    assert block, "@theme inline block is missing"
    (ROLES + STIMULI).each { |role| assert_includes block, "--color-#{role}: var(--#{role})", role }
  end

  test "every theme defines every role" do
    ApplicationHelper::THEMES.each do |theme|
      block = theme_block(theme)
      assert block, "no [data-theme=\"#{theme}\"] block"
      (ROLES + STIMULI).each { |role| assert_match(/--#{role}:\s*\S/, block, "#{theme} lacks --#{role}") }
    end
  end

  test "the light theme is also the default without JavaScript" do
    assert_match(/:root,\s*\[data-theme="light"\]/, CSS)
  end

  test "stimulus colors keep hue and chroma in every theme, only lightness changes" do
    STIMULI.each do |role|
      values = ApplicationHelper::THEMES.map do |theme|
        block = theme_block(theme)
        match = block.match(/--#{role}:\s*oklch\(\s*([\d.]+)\s+([\d.]+)\s+([\d.]+)\s*\)/)
        match&.captures
      end
      assert(values.all?, "#{role} must be written as oklch(L C H) in every theme")
      assert_equal 1, values.map { |_l, _c, h| h }.uniq.size, "#{role} hue differs between themes"
      assert_equal 1, values.map { |_l, c, _h| c }.uniq.size, "#{role} chroma differs between themes"
    end
  end

  test "each theme tells the browser its color scheme" do
    ApplicationHelper::THEMES.each { |theme| assert_match(/color-scheme:\s*#{theme}/, theme_block(theme), theme) }
  end

  test "every palette defines accents for light and dark appearances" do
    ApplicationHelper::PALETTES.each do |palette|
      [ false, true ].each do |dark|
        block = palette_block(palette, dark: dark)
        assert block, "#{palette} is missing its #{dark ? "dark" : "light"} palette"
        assert_match(/--accent:\s*oklch\(/, block)
        assert_match(/--accent-secondary:\s*oklch\(/, block)
      end
    end
  end

  test "every palette has a distinct preview swatch" do
    ApplicationHelper::PALETTES.each do |palette|
      assert_match(/\.palette-swatch\[data-palette-swatch="#{palette}"\]\s*\{/, CSS)
    end
  end
end
