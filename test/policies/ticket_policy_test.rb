require "test_helper"

class TicketPolicyTest < ActiveSupport::TestCase
  def setup
    Comment.delete_all
    Ticket.delete_all
    User.delete_all

    @admin = User.create!(name: "Admin", email: "admin@example.com", role: :admin, password: "Password123!", password_confirmation: "Password123!")
    @agent = User.create!(name: "Agent", email: "agent@example.com", role: :agent, password: "Password123!", password_confirmation: "Password123!")
    @customer = User.create!(name: "Customer", email: "customer@example.com", role: :customer, password: "Password123!", password_confirmation: "Password123!")
    @other_customer = User.create!(name: "Other", email: "other@example.com", role: :customer, password: "Password123!", password_confirmation: "Password123!")

    @ticket = Ticket.create!(
      title: "Erro no checkout",
      description: "Pagamento nao conclui",
      priority: :high,
      status: :open,
      customer: @customer
    )
  end

  test "customer only sees own tickets in scope" do
    Ticket.create!(
      title: "Outro ticket",
      description: "Outro problema",
      priority: :low,
      status: :open,
      customer: @other_customer
    )

    scoped = TicketPolicy::Scope.new(@customer, Ticket.all).resolve
    assert_equal [ @ticket.id ], scoped.pluck(:id)
  end

  test "agent sees all tickets in scope" do
    other = Ticket.create!(
      title: "Outro ticket",
      description: "Outro problema",
      priority: :low,
      status: :open,
      customer: @other_customer
    )

    scoped_ids = TicketPolicy::Scope.new(@agent, Ticket.all).resolve.pluck(:id)
    assert_includes scoped_ids, @ticket.id
    assert_includes scoped_ids, other.id
  end

  test "customer cannot assign ticket" do
    policy = TicketPolicy.new(@customer, @ticket)

    assert_not policy.assign?
  end

  test "agent can assign and change status" do
    policy = TicketPolicy.new(@agent, @ticket)

    assert policy.assign?
    assert policy.change_status?
  end

  test "customer can close own resolved ticket" do
    @ticket.update!(status: :in_progress)
    @ticket.update!(status: :resolved)

    policy = TicketPolicy.new(@customer, @ticket)

    assert policy.close?
  end

  test "customer cannot close own non resolved ticket" do
    policy = TicketPolicy.new(@customer, @ticket)

    assert_not policy.close?
  end

  test "customer cannot view internal comments permission" do
    policy = TicketPolicy.new(@customer, @ticket)

    assert_not policy.view_internal_comments?
  end

  test "admin can destroy ticket" do
    policy = TicketPolicy.new(@admin, @ticket)

    assert policy.destroy?
  end
end
