module Admin
  class DashboardController < ApplicationController
    before_action :authenticate_user!
    before_action :ensure_admin!

    def index
      @total_users = User.count
      @total_customers = User.customer.count
      @total_agents = User.agent.count
      @open_tickets = Ticket.where(status: %i[open in_progress waiting_customer]).count
      @overdue_tickets = Ticket.overdue.count
    end

    private

    def ensure_admin!
      return if current_user&.admin?

      render_forbidden
    end
  end
end
