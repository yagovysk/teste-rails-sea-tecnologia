module Users
  class RegistrationsController < Devise::RegistrationsController
    def create
      super do |resource|
        next unless resource.persisted?

        TeamNotificationService.notify_customer_account_created(resource) if resource.customer?

        flash[:notice] = if resource.active_for_authentication?
          "Conta criada com sucesso."
        else
          "Conta criada com sucesso. Verifique seu email para confirmar a conta."
        end
      end
    end
  end
end
