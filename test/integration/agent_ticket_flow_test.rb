require "test_helper"

class AgentTicketFlowTest < ActionDispatch::IntegrationTest
  def setup
    Comment.delete_all
    Ticket.delete_all
    User.delete_all

    @admin = User.create!(
      name: "Admin",
      email: "admin_agent_flow@example.com",
      role: :admin,
      password: "Password123!",
      password_confirmation: "Password123!"
    )

    @agent = User.create!(
      name: "Agent",
      email: "agent_flow@example.com",
      role: :agent,
      password: "Password123!",
      password_confirmation: "Password123!"
    )

    @customer = User.create!(
      name: "Customer",
      email: "customer_agent_flow@example.com",
      role: :customer,
      password: "Password123!",
      password_confirmation: "Password123!"
    )
  end

  test "customer and agent have different login pages" do
    get customer_sign_in_path
    assert_response :success
    assert_match(/Acesso Cliente/, response.body)

    get agent_sign_in_path
    assert_response :success
    assert_match(/Acesso Agente\/Admin/, response.body)
    assert_match(/Conta criada pelo admin/, response.body)
  end

  test "unauthenticated agent area redirects to agent portal" do
    get agent_tickets_path

    assert_response :redirect
    assert_redirected_to agent_sign_in_path
  end

  test "portal login blocks role mismatch" do
    post agent_sign_in_path, params: {
      user: {
        email: @customer.email,
        password: "Password123!"
      }
    }

    assert_response :unprocessable_entity
    assert_match(/Use o login de cliente/, response.body)

    post customer_sign_in_path, params: {
      user: {
        email: @agent.email,
        password: "Password123!"
      }
    }

    assert_response :unprocessable_entity
    assert_match(/Use o login de agente\/admin/, response.body)
  end

  test "agent portal shows friendly message for invalid credentials" do
    post agent_sign_in_path, params: {
      user: {
        login: "nao.existe@example.com",
        password: "SenhaInvalida123!"
      }
    }

    assert_response :unprocessable_entity
    assert_match(/Email\/usuario ou senha invalidos/, response.body)
  end

  test "agent portal shows friendly message for blank credentials" do
    post agent_sign_in_path, params: {
      user: {
        login: "",
        password: ""
      }
    }

    assert_response :unprocessable_entity
    assert_match(/Email\/usuario ou senha invalidos/, response.body)
  end

  test "admin can login through admin portal and is redirected to admin area" do
    post admin_sign_in_path, params: {
      user: {
        login: @admin.email,
        password: "Password123!"
      }
    }

    assert_response :redirect
    assert_redirected_to admin_dashboard_path
  end

  test "admin can create an agent account" do
    sign_in @admin

    assert_difference("User.count", 1) do
      post "/admin/users", params: {
        user: {
          name: "Novo Agente",
          email: "novo.agent@example.com",
          role: "agent",
          password: "Password123!",
          password_confirmation: "Password123!"
        }
      }
    end

    assert_response :created
    assert_equal "agent", User.find_by!(email: "novo.agent@example.com").role
  end

  test "agent can filter tickets by status priority and sla" do
    open_high = Ticket.create!(
      title: "Falha API",
      description: "Erro 500 em producao",
      priority: :high,
      customer: @customer
    )

    overdue_low = Ticket.create!(
      title: "Pagamento lento",
      description: "Fila de processamento",
      priority: :low,
      customer: @customer
    )
    overdue_low.update_column(:due_at, 2.hours.ago)

    resolved = Ticket.create!(
      title: "Bug de sessao",
      description: "Corrigido",
      priority: :medium,
      customer: @customer
    )
    resolved.update!(status: :in_progress)
    resolved.update!(status: :resolved)

    sign_in @agent

    get agent_tickets_path(status: "open", priority: "high", sla: "all")
    assert_response :success
    assert_match(/Falha API/, response.body)
    assert_no_match(/Bug de sessao/, response.body)

    get agent_tickets_path(status: "all", priority: "all", sla: "overdue")
    assert_response :success
    assert_match(/Pagamento lento/, response.body)
    assert_match(/Overdue|Estourado/, response.body)

    assert open_high.present?
  end

  test "agent ticket list supports pagination" do
    12.times do |index|
      Ticket.create!(
        title: "Ticket paginado #{index}",
        description: "Descricao #{index}",
        priority: :medium,
        customer: @customer
      )
    end

    sign_in @agent

    get agent_tickets_path
    assert_response :success
    assert_match(/>Ticket paginado 11</, response.body)
    assert_no_match(/>Ticket paginado 1</, response.body)
    assert_match(/Pagina 1 de 2/, response.body)

    get agent_tickets_path(page: 2)
    assert_response :success
    assert_match(/>Ticket paginado 1</, response.body)
    assert_match(/>Ticket paginado 0</, response.body)
    assert_match(/Pagina 2 de 2/, response.body)
  end

  test "agent can assume and progress ticket status" do
    ticket = Ticket.create!(
      title: "Erro no checkout",
      description: "Nao finaliza compra",
      priority: :high,
      customer: @customer
    )

    sign_in @agent

    patch assign_agent_ticket_path(ticket)
    assert_response :redirect
    assert_equal @agent.id, ticket.reload.agent_id

    patch change_status_agent_ticket_path(ticket), params: { status: "in_progress" }
    assert_response :redirect
    assert_equal "in_progress", ticket.reload.status

    patch change_status_agent_ticket_path(ticket), params: { status: "resolved" }
    assert_response :redirect
    assert_equal "resolved", ticket.reload.status
  end

  test "internal comments are visible to agent and hidden from customer" do
    ticket = Ticket.create!(
      title: "Erro de envio",
      description: "Nao entrega email",
      priority: :medium,
      customer: @customer
    )

    sign_in @agent
    post agent_ticket_comments_path(ticket), params: {
      comment: {
        body: "Investigar fila do worker",
        internal: true
      }
    }
    assert_response :redirect

    get agent_ticket_path(ticket)
    assert_response :success
    assert_match(/Investigar fila do worker/, response.body)
    assert_match(/Nota interna/, response.body)

    sign_out @agent
    sign_in @customer

    get customer_ticket_path(ticket)
    assert_response :success
    assert_no_match(/Investigar fila do worker/, response.body)
    assert_no_match(/Nota interna/, response.body)
  end
end
