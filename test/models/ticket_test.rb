require "test_helper"

class TicketTest < ActiveSupport::TestCase
  setup do
    Comment.delete_all
    Ticket.delete_all
    User.delete_all

    @customer = User.create!(
      name: "Cliente Modelo",
      email: "cliente.modelo@example.com",
      role: :customer,
      password: "Password123!",
      password_confirmation: "Password123!"
    )
  end

  test "is invalid without title" do
    ticket = Ticket.new(description: "Sem titulo", priority: :medium, customer: @customer)

    assert_not ticket.valid?
    assert_includes ticket.errors[:title], "can't be blank"
  end

  test "assigns due_at on create" do
    ticket = Ticket.create!(title: "Erro A", description: "Detalhes", priority: :high, customer: @customer)

    assert_not_nil ticket.due_at
    assert ticket.due_at > ticket.created_at
  end

  test "prevents invalid status transition" do
    ticket = Ticket.create!(title: "Erro B", description: "Detalhes", priority: :medium, customer: @customer)

    ticket.status = :resolved

    assert_not ticket.save
    assert_includes ticket.errors[:status].join(" "), "is not allowed"
  end

  test "allows valid status transition chain" do
    ticket = Ticket.create!(title: "Erro C", description: "Detalhes", priority: :medium, customer: @customer)

    assert ticket.update(status: :in_progress)
    assert ticket.update(status: :resolved)
    assert ticket.update(status: :closed)
  end
end
