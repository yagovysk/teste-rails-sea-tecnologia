class ApplicationController < ActionController::Base
  include Authorization

  before_action :configure_permitted_parameters, if: :devise_controller?
  before_action :set_security_headers

  # Only allow modern browsers supporting webp images, web push, badges, import maps, CSS nesting, and CSS :has.
  allow_browser versions: :modern

  rescue_from Authorization::NotAuthorizedError, with: :render_forbidden

  private

  def configure_permitted_parameters
    devise_parameter_sanitizer.permit(:sign_up, keys: [ :name, :username ])
    devise_parameter_sanitizer.permit(:account_update, keys: [ :name, :username ])
  end

  def after_sign_in_path_for(resource)
    return customer_tickets_path if resource.respond_to?(:customer?) && resource.customer?
    return agent_tickets_path if resource.respond_to?(:agent?) && resource.agent?
    return admin_users_path if resource.respond_to?(:admin?) && resource.admin?

    tickets_path
  end

  def after_sign_out_path_for(_resource_or_scope)
    unauthenticated_root_path
  end

  def set_security_headers
    response.set_header("X-Content-Type-Options", "nosniff")
    response.set_header("X-Frame-Options", "DENY")
    response.set_header("Referrer-Policy", "strict-origin-when-cross-origin")
    response.set_header("Permissions-Policy", "geolocation=(), microphone=(), camera=(), payment=()")
    response.set_header("Cross-Origin-Opener-Policy", "same-origin")
    response.set_header("Cross-Origin-Resource-Policy", "same-origin")
  end

  def render_forbidden
    head :forbidden
  end
end
