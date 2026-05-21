require "test_helper"

class UserTest < ActiveSupport::TestCase
  test "normalizes email before validation" do
    user = User.create!(
      name: "Teste",
      email: "  USER.TEST@Example.COM  ",
      role: :customer,
      password: "Password123!",
      password_confirmation: "Password123!"
    )

    assert_equal "user.test@example.com", user.email
  end

  test "fills name from email when name is blank" do
    user = User.create!(
      name: "",
      email: "joao.silva@example.com",
      role: :customer,
      password: "Password123!",
      password_confirmation: "Password123!"
    )

    assert_equal "Joao Silva", user.name
  end
end
