require "application_system_test_case"

class AgentPortalSystemTest < ApplicationSystemTestCase
  setup do
    Comment.delete_all
    Ticket.delete_all
    User.delete_all

    @agent = User.create!(
      name: "Agent System",
      email: "agent.system@example.com",
      role: :agent,
      password: "Password123!",
      password_confirmation: "Password123!"
    )

    customer = User.create!(
      name: "Customer System",
      email: "customer.system@example.com",
      role: :customer,
      password: "Password123!",
      password_confirmation: "Password123!"
    )

    @ticket = Ticket.create!(
      title: "Falha no pagamento",
      description: "Erro de autorizacao no checkout",
      priority: :high,
      customer: customer
    )
  end

  test "agent login and turbo actions in ticket detail" do
    visit agent_sign_in_path

    fill_in "Email", with: @agent.email
    fill_in "Senha", with: "Password123!"
    click_button "Entrar como Agente/Admin"

    assert_text "Painel do Agente"
    assert_text "Falha no pagamento"

    click_link "Ver"

    assert_text "Ticket ##{@ticket.id}"
    click_button "Assumir ticket"
    assert_text "Agent System"

    click_button "In progress"
    assert_text "IN PROGRESS"

    fill_in "Comentario", with: "Investigando logs da transacao"
    check "Marcar como nota interna (visivel apenas para agentes e admins)"
    click_button "Enviar comentario"

    assert_text "Investigando logs da transacao"
    assert_text "NOTA INTERNA"
  end
end
