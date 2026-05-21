require "test_helper"

class LandingPageTest < ActionDispatch::IntegrationTest
  test "unauthenticated root renders landing page with expected texts and links" do
    get unauthenticated_root_path

    assert_response :success
    assert_match(/Sistema de Suporte ao Cliente/, response.body)
    assert_match(/Abra chamados de suporte, acompanhe o andamento dos seus tickets e converse com a equipe de atendimento\./, response.body)
    assert_match(/Entrar como cliente/, response.body)
    assert_match(/Criar conta/, response.body)
    assert_match(/Acesso interno:/, response.body)
    assert_match(/\[Agente\]/, response.body)
    assert_match(/\[Administrador\]/, response.body)
  end

  test "security headers are present in responses" do
    get unauthenticated_root_path

    assert_equal "nosniff", response.headers["X-Content-Type-Options"]
    assert_equal "DENY", response.headers["X-Frame-Options"]
    assert_equal "strict-origin-when-cross-origin", response.headers["Referrer-Policy"]
    assert_equal "same-origin", response.headers["Cross-Origin-Opener-Policy"]
    assert_equal "same-origin", response.headers["Cross-Origin-Resource-Policy"]
    assert_match(/geolocation=\(\)/, response.headers["Permissions-Policy"].to_s)
  end
end
