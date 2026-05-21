require "test_helper"

class UserTest < ActiveSupport::TestCase
  test "normalizes username before validation" do
    user = User.create!(
      name: "Teste",
      username: "  Meu.Usuario  ",
      email: "user.username@example.com",
      role: :customer,
      password: "Password123!",
      password_confirmation: "Password123!"
    )

    assert_equal "meu.usuario", user.username
  end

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

  test "fills username from email when username is blank" do
    user = User.create!(
      name: "Cliente",
      username: "",
      email: "maria.souza@example.com",
      role: :customer,
      password: "Password123!",
      password_confirmation: "Password123!"
    )

    assert_equal "maria.souza", user.username
  end

  test "requires password with letter number and special character" do
    user = User.new(
      name: "Senha Fraca",
      username: "senha.fraca",
      email: "senha.fraca@example.com",
      role: :customer,
      password: "password",
      password_confirmation: "password"
    )

    assert_not user.valid?
    assert_includes user.errors[:password], "deve ter no minimo 8 caracteres, com letra, numero e caractere especial"
  end
end
