require "test_helper"

class I18nPluralizationTest < ActiveSupport::TestCase
  def plural(count, locale) = I18n.t("insights.summary.count", count: count, locale: locale)

  test "russian uses one, few and many forms" do
    assert_equal "1 прохождение", plural(1, :ru)
    assert_equal "21 прохождение", plural(21, :ru)
    assert_equal "2 прохождения", plural(2, :ru)
    assert_equal "4 прохождения", plural(4, :ru)
    assert_equal "5 прохождений", plural(5, :ru)
    assert_equal "11 прохождений", plural(11, :ru)
    assert_equal "12 прохождений", plural(12, :ru)
    assert_equal "0 прохождений", plural(0, :ru)
    assert_equal "102 прохождения", plural(102, :ru)
  end

  test "english keeps one and other" do
    assert_equal "1 play-through", plural(1, :en)
    assert_equal "2 play-throughs", plural(2, :en)
    assert_equal "0 play-throughs", plural(0, :en)
  end

  test "portuguese uses one and other forms" do
    assert_equal "1 teste", plural(1, :pt)
    assert_equal "2 testes", plural(2, :pt)
    assert_equal "0 testes", plural(0, :pt)
  end

  test "french uses the singular form for zero and one" do
    assert_equal "0 passage", plural(0, :fr)
    assert_equal "1 passage", plural(1, :fr)
    assert_equal "2 passages", plural(2, :fr)
  end

  test "italian uses one and other forms" do
    assert_equal "1 esecuzione", plural(1, :it)
    assert_equal "2 esecuzioni", plural(2, :it)
    assert_equal "0 esecuzioni", plural(0, :it)
  end

  test "japanese uses the single plural form" do
    assert_equal "0回", plural(0, :ja)
    assert_equal "1回", plural(1, :ja)
    assert_equal "2回", plural(2, :ja)
    assert_equal "100回", plural(100, :ja)
  end

  test "arabic uses all six plural categories" do
    assert_equal "0 محاولة لعب", plural(0, :ar)
    assert_equal "1 محاولة لعب", plural(1, :ar)
    assert_equal "2 محاولتا لعب", plural(2, :ar)
    assert_equal "3 محاولات لعب", plural(3, :ar)
    assert_equal "11 محاولة لعب", plural(11, :ar)
    assert_equal "100 محاولة لعب", plural(100, :ar)
  end

  test "german uses one and other forms" do
    assert_equal "1 Durchlauf", plural(1, :de)
    assert_equal "2 Durchläufe", plural(2, :de)
    assert_equal "0 Durchläufe", plural(0, :de)
  end
end
