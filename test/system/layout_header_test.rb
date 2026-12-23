require_relative "application_system_test_case"

class LayoutHeaderTest < ApplicationSystemTestCase
  test "fixed header stays flush with the viewport top while scrolling" do
    page.driver.browser.manage.window.resize_to(390, 844)
    visit games_path(locale: :en)

    assert_equal 0, page.evaluate_script("document.querySelector('nav').getBoundingClientRect().top")

    page.execute_script("window.scrollTo(0, 300)")
    assert_equal 0, page.evaluate_script("document.querySelector('nav').getBoundingClientRect().top")
  end
end
