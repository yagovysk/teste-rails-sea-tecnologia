require "test_helper"

class PermissionsEnforcementTest < ActionDispatch::IntegrationTest
  def setup
    Comment.delete_all
    Ticket.delete_all
    User.delete_all

    @admin = User.create!(name: "Admin", email: "admin_integration@example.com", role: :admin, password: "Password123!", password_confirmation: "Password123!")
    @agent = User.create!(name: "Agent", email: "agent_integration@example.com", role: :agent, password: "Password123!", password_confirmation: "Password123!")
    @customer = User.create!(name: "Customer", email: "customer_integration@example.com", role: :customer, password: "Password123!", password_confirmation: "Password123!")
    @other_customer = User.create!(name: "Other", email: "other_integration@example.com", role: :customer, password: "Password123!", password_confirmation: "Password123!")

    @customer_ticket = Ticket.create!(
      title: "Pedido atrasado",
      description: "Sem atualizacao do pedido",
      priority: :medium,
      customer: @customer
    )

    @other_ticket = Ticket.create!(
      title: "Falha de login",
      description: "Erro 500",
      priority: :high,
      customer: @other_customer
    )
  end

  test "customer cannot list users" do
    sign_in @customer
    get "/admin/users"

    assert_response :forbidden
  end

  test "admin can list users" do
    sign_in @admin
    get "/admin/users"

    assert_response :success
  end

  test "customer cannot access another customer ticket" do
    sign_in @customer
    get "/tickets/#{@other_ticket.id}"

    assert_response :not_found
  end

  test "agent can access ticket queue" do
    sign_in @agent
    get "/tickets"

    assert_response :success
  end

  test "customer cannot assign ticket" do
    sign_in @customer
    patch "/tickets/#{@customer_ticket.id}/assign", params: { agent_id: @agent.id }

    assert_response :forbidden
  end

  test "agent can assign ticket" do
    sign_in @agent
    patch "/tickets/#{@customer_ticket.id}/assign", params: { agent_id: @agent.id }

    assert_response :success
    assert_equal @agent.id, @customer_ticket.reload.agent_id
  end

  test "customer cannot create internal comment" do
    sign_in @customer
    post "/tickets/#{@customer_ticket.id}/comments",
      params: { comment: { body: "nota interna", internal: true } }

    assert_response :forbidden
  end
end
