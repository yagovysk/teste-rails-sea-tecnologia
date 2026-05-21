module Agent
  class TicketsController < ApplicationController
    PER_PAGE = 10

    before_action :authenticate_agent_portal!
    before_action :ensure_agent_or_admin!
    before_action :set_ticket, only: %i[show assign change_status]

    def index
      @status_filter = params[:status].presence || "open"
      @priority_filter = params[:priority].presence || "all"
      @sla_filter = params[:sla].presence || "all"
      @query = params[:q].to_s.strip

      @tickets = policy_scope(Ticket).order(created_at: :desc)
      @tickets = apply_status_filter(@tickets)
      @tickets = apply_priority_filter(@tickets)
      @tickets = apply_search(@tickets)
      @tickets = apply_sla_filter(@tickets)

      @page = [ params[:page].to_i, 1 ].max
      @total_count = @tickets.count
      @total_pages = [ (@total_count.to_f / PER_PAGE).ceil, 1 ].max
      @tickets = @tickets.offset((@page - 1) * PER_PAGE).limit(PER_PAGE)
    end

    def show
      authorize!(@ticket, :show?)
      @comments = policy_scope(@ticket.comments).order(:created_at)
      @comment = @ticket.comments.new
      @allowed_statuses = Ticket::STATUS_TRANSITIONS.fetch(@ticket.status, [])
    end

    def assign
      authorize!(@ticket, :assign?)
      @ticket.update!(agent: current_user)

      respond_to do |format|
        format.turbo_stream
        format.html { redirect_to agent_ticket_path(@ticket), notice: "Ticket assumido com sucesso." }
      end
    end

    def change_status
      authorize!(@ticket, :change_status?)
      @ticket.status = params.require(:status)
      @ticket.closed_at = Time.current if @ticket.status == "closed"

      if @ticket.save
        respond_to do |format|
          format.turbo_stream
          format.html { redirect_to agent_ticket_path(@ticket), notice: "Status atualizado." }
        end
      else
        respond_to do |format|
          format.turbo_stream { render :change_status, status: :unprocessable_entity }
          format.html { redirect_to agent_ticket_path(@ticket), alert: @ticket.errors.full_messages.to_sentence }
        end
      end
    end

    private

    def authenticate_agent_portal!
      return if user_signed_in?

      redirect_to agent_sign_in_path
    end

    def set_ticket
      @ticket = policy_scope(Ticket).find(params[:id])
    end

    def ensure_agent_or_admin!
      return if current_user&.agent? || current_user&.admin?

      render_forbidden
    end

    def apply_status_filter(scope)
      case @status_filter
      when "all"
        scope
      when "open"
        scope.where(status: %i[open in_progress waiting_customer])
      else
        scope.where(status: @status_filter)
      end
    end

    def apply_priority_filter(scope)
      return scope if @priority_filter == "all"

      scope.where(priority: @priority_filter)
    end

    def apply_search(scope)
      return scope if @query.blank?

      scope.where("title ILIKE :q OR description ILIKE :q", q: "%#{@query}%")
    end

    def apply_sla_filter(scope)
      case @sla_filter
      when "all"
        scope
      when "overdue"
        scope.overdue
      when "warning", "on_time"
        ids = scope.select { |ticket| ticket.sla_state == @sla_filter }.map(&:id)
        scope.where(id: ids)
      else
        scope
      end
    end
  end
end
