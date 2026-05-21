require "test_helper"

class AdminCustomerManagementTest < ActionDispatch::IntegrationTest
  def setup
    Comment.delete_all
    Ticket.delete_all
    User.delete_all

    @admin = User.create!(
      name: "Admin Manager",
      email: "admin.customers@example.com",
      role: :admin,
      password: "Password123!",
      password_confirmation: "Password123!"
    )

    @agent = User.create!(
      name: "Agent Blocked",
      email: "agent.blocked@example.com",
      role: :agent,
      password: "Password123!",
      password_confirmation: "Password123!"
    )

    @customer = User.create!(
      name: "Customer Managed",
      email: "customer.managed@example.com",
      role: :customer,
      password: "Password123!",
      password_confirmation: "Password123!"
    )
  end

  test "admin can list create update and delete customers in admin area" do
    sign_in @admin

    get admin_customers_path
    assert_response :success
    assert_match(/Clientes \(Admin\)/, response.body)
    assert_match(/Customer Managed|Cliente Managed/, response.body)

    assert_difference("User.where(role: :customer).count", 1) do
      post admin_customers_path, params: {
        user: {
          name: "Novo Cliente",
          email: "novo.customer@example.com",
          password: "Password123!",
          password_confirmation: "Password123!"
        }
      }
    end

    created = User.find_by!(email: "novo.customer@example.com")
    assert_equal "customer", created.role
    assert_redirected_to admin_customer_path(created)

    patch admin_customer_path(created), params: {
      user: {
        name: "Novo Cliente Atualizado",
        email: "novo.customer.updated@example.com",
        password: "",
        password_confirmation: ""
      }
    }

    assert_redirected_to admin_customer_path(created)
    created.reload
    assert_equal "Novo Cliente Atualizado", created.name
    assert_equal "novo.customer.updated@example.com", created.email
    assert_equal "customer", created.role

    assert_difference("User.where(role: :customer).count", -1) do
      delete admin_customer_path(created)
    end

    assert_redirected_to admin_customers_path
  end

  test "agent cannot access admin customer management" do
    sign_in @agent

    get admin_customers_path
    assert_response :forbidden
  end

  test "admin can execute agent actions in agent panel" do
    ticket = Ticket.create!(
      title: "Ticket admin agent actions",
      description: "Admin atuando como agente",
      priority: :high,
      customer: @customer
    )

    sign_in @admin

    patch assign_agent_ticket_path(ticket)
    assert_response :redirect
    assert_equal @admin.id, ticket.reload.agent_id

    patch change_status_agent_ticket_path(ticket), params: { status: "in_progress" }
    assert_response :redirect
    assert_equal "in_progress", ticket.reload.status
  end
end
