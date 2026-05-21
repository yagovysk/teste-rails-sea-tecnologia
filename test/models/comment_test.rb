require "test_helper"

class CommentTest < ActiveSupport::TestCase
  setup do
    Comment.delete_all
    Ticket.delete_all
    User.delete_all

    @customer = User.create!(
      name: "Cliente Comentario",
      email: "cliente.comentario@example.com",
      role: :customer,
      password: "Password123!",
      password_confirmation: "Password123!"
    )
    @agent = User.create!(
      name: "Agente Comentario",
      email: "agente.comentario@example.com",
      role: :agent,
      password: "Password123!",
      password_confirmation: "Password123!"
    )
    @ticket = Ticket.create!(
      title: "Erro de comentario",
      description: "Detalhes",
      priority: :low,
      customer: @customer
    )
  end

  test "is invalid without body" do
    comment = Comment.new(ticket: @ticket, author: @agent, body: "")

    assert_not comment.valid?
    assert_includes comment.errors[:body], "can't be blank"
  end

  test "is valid with required associations and body" do
    comment = Comment.new(ticket: @ticket, author: @agent, body: "Investigando")

    assert comment.valid?
  end
end
