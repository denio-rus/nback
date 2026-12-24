require_relative "application_system_test_case"

class ArabicFormDirectionTest < ApplicationSystemTestCase
  test "Arabic registration uses right-to-left text entry and keeps technical fields left-to-right" do
    visit new_registration_path(locale: :ar)

    assert_equal "rtl", page.evaluate_script("getComputedStyle(document.querySelector('#user_nickname')).direction")
    assert_equal "right", page.evaluate_script("getComputedStyle(document.querySelector('#user_nickname')).textAlign")

    assert_equal "ltr", page.evaluate_script("getComputedStyle(document.querySelector('#user_email')).direction")
    assert_equal "left", page.evaluate_script("getComputedStyle(document.querySelector('#user_email')).textAlign")
    assert_equal "ltr", page.evaluate_script("getComputedStyle(document.querySelector('#user_password')).direction")
  end

  test "English form fields keep their normal left-to-right direction" do
    visit new_registration_path(locale: :en)

    assert_equal "ltr", page.evaluate_script("getComputedStyle(document.querySelector('#user_nickname')).direction")
    assert_equal "left", page.evaluate_script("getComputedStyle(document.querySelector('#user_nickname')).textAlign")
  end
end
