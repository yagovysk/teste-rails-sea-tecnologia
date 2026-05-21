require "test_helper"

class CustomerTicketFlowTest < ActionDispatch::IntegrationTest
  def setup
    Comment.delete_all
    Ticket.delete_all
    User.delete_all
    ActionMailer::Base.deliveries.clear

    @admin = User.create!(
      name: "Admin One",
      username: "admin.one",
      email: "admin_flow@example.com",
      role: :admin,
      password: "Password123!",
      password_confirmation: "Password123!"
    )

    @agent = User.create!(
      name: "Agent One",
      username: "agent.one",
      email: "agent_flow@example.com",
      role: :agent,
      password: "Password123!",
      password_confirmation: "Password123!"
    )

    @customer = User.create!(
      name: "Customer One",
      username: "customer.one",
      email: "customer_flow@example.com",
      role: :customer,
      password: "Password123!",
      password_confirmation: "Password123!"
    )
  end

  test "customer can create account and authenticate" do
    assert_difference("User.count", 1) do
      post "/users", params: {
        user: {
          name: "Novo Cliente",
          username: "novo.cliente",
          email: "novo_customer@example.com",
          password: "Password123!",
          password_confirmation: "Password123!"
        }
      }
    end

    assert_response :redirect
    follow_redirect!
    assert_response :success
    assert_match(/Conta criada com sucesso/, response.body)

    team_notification = ActionMailer::Base.deliveries.find do |email|
      email.subject.include?("Conta criada com sucesso")
    end

    assert team_notification.present?
    assert_equal [ @admin.email, @agent.email ].sort, team_notification.to.sort
  end

  test "unauthenticated customer area redirects to customer portal" do
    get customer_tickets_path

    assert_response :redirect
    assert_redirected_to customer_sign_in_path
  end

  test "customer portal shows friendly message for invalid credentials" do
    post customer_sign_in_path, params: {
      user: {
        login: "nao.existe@example.com",
        password: "SenhaInvalida123!"
      }
    }

    assert_response :unprocessable_entity
    assert_match(/Email\/usuario ou senha invalidos/, response.body)
  end

  test "customer portal shows friendly message for blank credentials" do
    post customer_sign_in_path, params: {
      user: {
        login: "",
        password: ""
      }
    }

    assert_response :unprocessable_entity
    assert_match(/Email\/usuario ou senha invalidos/, response.body)
  end

  test "customer can open and update ticket" do
    sign_in @customer

    assert_difference("Ticket.count", 1) do
      post customer_tickets_path, params: {
        ticket: {
          title: "Checkout falhando",
          description: "Erro ao finalizar pedido",
          priority: "high"
        }
      }
    end

    ticket = Ticket.order(:id).last
    assert_redirected_to customer_ticket_path(ticket)

    created_notification = ActionMailer::Base.deliveries.find do |email|
      email.subject.include?("Ticket enviado pelo cliente")
    end
    assert created_notification.present?
    assert_equal [ @admin.email, @agent.email ].sort, created_notification.to.sort

    patch customer_ticket_path(ticket), params: {
      ticket: {
        title: "Checkout falhando - atualizado",
        description: "Erro persiste em cartoes",
        priority: "urgent"
      }
    }

    assert_redirected_to customer_ticket_path(ticket)
    ticket.reload
    assert_equal "Checkout falhando - atualizado", ticket.title
    assert_equal "urgent", ticket.priority

    updated_notification = ActionMailer::Base.deliveries.find do |email|
      email.subject.include?("Ticket alterado pelo cliente")
    end
    assert updated_notification.present?
    assert_equal [ @admin.email, @agent.email ].sort, updated_notification.to.sort
  end

  test "customer can comment and close after resolved" do
    sign_in @customer

    ticket = Ticket.create!(
      title: "Problema de login",
      description: "Nao entra na conta",
      priority: :medium,
      customer: @customer,
      agent: @agent
    )

    assert_difference("Comment.count", 1) do
      post customer_ticket_comments_path(ticket), params: {
        comment: { body: "Tenho mais detalhes do erro" }
      }
    end

    comment_notification = ActionMailer::Base.deliveries.find do |email|
      email.subject.include?("Comentario enviado pelo cliente")
    end
    assert comment_notification.present?
    assert_equal [ @admin.email, @agent.email ].sort, comment_notification.to.sort

    ticket.update!(status: :in_progress)
    ticket.update!(status: :resolved)

    patch close_customer_ticket_path(ticket)

    assert_redirected_to customer_ticket_path(ticket)
    assert_equal "closed", ticket.reload.status
  end

  test "customer can filter and search tickets" do
    pending = Ticket.create!(
      title: "Pagamento travado",
      description: "Status pendente",
      priority: :low,
      customer: @customer
    )

    resolved = Ticket.create!(
      title: "Erro no cadastro",
      description: "Ja resolvido",
      priority: :medium,
      customer: @customer
    )
    resolved.update!(status: :in_progress)
    resolved.update!(status: :resolved)

    closed = Ticket.create!(
      title: "Bug antigo",
      description: "Fechado",
      priority: :low,
      customer: @customer
    )
    closed.update!(status: :in_progress)
    closed.update!(status: :resolved)
    closed.update!(status: :closed)

    sign_in @customer

    get customer_tickets_path(status: "resolved")
    assert_response :success
    assert_match(/Erro no cadastro/, response.body)
    assert_no_match(/Pagamento travado/, response.body)

    get customer_tickets_path(status: "all", q: "pagamento")
    assert_response :success
    assert_match(/Pagamento travado/, response.body)
    assert_no_match(/Erro no cadastro/, response.body)

    assert pending.present?
  end

  test "customer ticket list supports pagination" do
    12.times do |index|
      Ticket.create!(
        title: "Ticket customer #{index}",
        description: "Descricao customer #{index}",
        priority: :medium,
        customer: @customer
      )
    end

    sign_in @customer

    get customer_tickets_path
    assert_response :success
    assert_match(/>Ticket customer 11</, response.body)
    assert_no_match(/>Ticket customer 1</, response.body)
    assert_match(/Pagina 1 de 2/, response.body)

    get customer_tickets_path(page: 2)
    assert_response :success
    assert_match(/>Ticket customer 1</, response.body)
    assert_match(/>Ticket customer 0</, response.body)
    assert_match(/Pagina 2 de 2/, response.body)
  end

  test "customer receives turbo stream on comment create" do
    sign_in @customer

    ticket = Ticket.create!(
      title: "Erro no app",
      description: "Tela congelada",
      priority: :low,
      customer: @customer
    )

    post customer_ticket_comments_path(ticket),
      params: { comment: { body: "Mais contexto do erro" } },
      headers: { "Accept" => "text/vnd.turbo-stream.html" }

    assert_response :success
    assert_includes response.media_type, "turbo-stream"
    assert_match(/comments_list/, response.body)
  end

  test "customer receives turbo stream on close when resolved" do
    sign_in @customer

    ticket = Ticket.create!(
      title: "Erro API",
      description: "Retorno incorreto",
      priority: :medium,
      customer: @customer
    )
    ticket.update!(status: :in_progress)
    ticket.update!(status: :resolved)

    patch close_customer_ticket_path(ticket),
      headers: { "Accept" => "text/vnd.turbo-stream.html" }

    assert_response :success
    assert_includes response.media_type, "turbo-stream"
    assert_match(/ticket_status/, response.body)
    assert_equal "closed", ticket.reload.status
  end
end
