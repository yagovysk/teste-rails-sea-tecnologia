require "test_helper"

class TicketTest < ActiveSupport::TestCase
  include ActiveSupport::Testing::TimeHelpers

  setup do
    Comment.delete_all
    Ticket.delete_all
    User.delete_all
    ActionMailer::Base.deliveries.clear

    @customer = User.create!(
      name: "Cliente Modelo",
      email: "cliente.modelo@example.com",
      role: :customer,
      password: "Password123!",
      password_confirmation: "Password123!"
    )

    @admin = User.create!(
      name: "Admin Modelo",
      email: "admin.modelo@example.com",
      role: :admin,
      password: "Password123!",
      password_confirmation: "Password123!"
    )

    @agent = User.create!(
      name: "Agente Modelo",
      email: "agente.modelo@example.com",
      role: :agent,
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

  test "sends email to customer when status changes" do
    ticket = Ticket.create!(title: "Erro D", description: "Detalhes", priority: :medium, customer: @customer)

    assert_difference("ActionMailer::Base.deliveries.size", 1) do
      ticket.update!(status: :in_progress)
    end

    email = ActionMailer::Base.deliveries.last
    assert_equal [ @customer.email ], email.to
    assert_match(/Atualizacao do ticket/, email.subject)
  end

  test "sends team email when ticket enters overdue sla" do
    ticket = Ticket.create!(title: "Erro SLA", description: "Detalhes", priority: :medium, customer: @customer)

    assert_difference("ActionMailer::Base.deliveries.size", 1) do
      ticket.update!(due_at: 5.minutes.ago)
    end

    email = ActionMailer::Base.deliveries.last
    assert_equal [ @admin.email, @agent.email ].sort, email.to.sort
    assert_match(/SLA estourado/, email.subject)
  end

  test "sends team email when ticket enters warning sla" do
    ticket = Ticket.create!(title: "Aviso SLA", description: "Detalhes", priority: :medium, customer: @customer)
    ticket.update_column(:created_at, 10.hours.ago)

    assert_difference("ActionMailer::Base.deliveries.size", 1) do
      ticket.update!(due_at: 1.hour.from_now)
    end

    email = ActionMailer::Base.deliveries.last
    assert_equal [ @admin.email, @agent.email ].sort, email.to.sort
    assert_match(/SLA em alerta/, email.subject)
  end

  test "does not resend sla alert if ticket remains in same sla state" do
    ticket = Ticket.create!(title: "Sem spam", description: "Detalhes", priority: :medium, customer: @customer)

    assert_difference("ActionMailer::Base.deliveries.size", 1) do
      ticket.update!(due_at: 5.minutes.ago)
    end

    assert_no_difference("ActionMailer::Base.deliveries.size") do
      ticket.update!(title: "Sem spam atualizado")
    end
  end
end
