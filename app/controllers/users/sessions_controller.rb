module Users
  class SessionsController < Devise::SessionsController
    def new_customer
      @portal = "customer"
      self.resource = resource_class.new(sign_in_params)
      clean_up_passwords(resource)
      render :new_customer
    end

    def new_agent
      @portal = "agent"
      self.resource = resource_class.new(sign_in_params)
      clean_up_passwords(resource)
      render :new_agent
    end

    def create
      handle_sign_in(params[:portal].to_s)
    end

    def create_customer
      handle_sign_in("customer")
    end

    def create_agent
      handle_sign_in("agent")
    end

    private

    def handle_sign_in(portal)
      self.resource = authenticate_for_portal

      if resource
        if portal == "agent" && resource.customer?
          sign_out(resource)
          flash.now[:alert] = "Use o login de cliente para esta conta."
          self.resource = resource_class.new(sign_in_params)
          clean_up_passwords(resource)
          return render :new_agent, status: :unprocessable_entity
        end

        if portal == "customer" && !resource.customer?
          sign_out(resource)
          flash.now[:alert] = "Use o login de agente/admin para esta conta."
          self.resource = resource_class.new(sign_in_params)
          clean_up_passwords(resource)
          return render :new_customer, status: :unprocessable_entity
        end

        set_flash_message!(:notice, :signed_in)
        sign_in(resource_name, resource)
        respond_with resource, location: after_sign_in_path_for(resource)
      else
        flash.now[:alert] = @inactive_message || "Email/usuario ou senha invalidos."
        self.resource = resource_class.new(sign_in_params)
        clean_up_passwords(resource)

        template = portal == "agent" ? :new_agent : :new_customer
        render template, status: :unprocessable_entity
      end
    end

    def authenticate_for_portal
      credentials = sign_in_params
      login = credentials[:login].presence || credentials[:email]
      normalized_login = login.to_s.strip.downcase
      password = credentials[:password].to_s

      candidate = resource_class.where("LOWER(email) = :value OR LOWER(username) = :value", value: normalized_login).first
      return unless candidate&.valid_password?(password)
      unless candidate.active_for_authentication?
        @inactive_message = I18n.t("devise.failure.#{candidate.inactive_message}")
        return
      end

      candidate
    end

    def sign_in_params
      params.fetch(resource_name, {}).permit(:login, :email, :password, :remember_me)
    end
  end
end
