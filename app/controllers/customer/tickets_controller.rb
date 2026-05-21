module Customer
  class TicketsController < ApplicationController
    PER_PAGE = 10

    before_action :authenticate_customer_portal!
    before_action :ensure_customer!
    before_action :set_ticket, only: %i[show edit update close]

    def index
      @status_filter = params[:status].presence || "open"
      @query = params[:q].to_s.strip

      @tickets = policy_scope(Ticket).order(created_at: :desc)
      @tickets = apply_status_filter(@tickets)
      @tickets = apply_search(@tickets)

      @page = [ params[:page].to_i, 1 ].max
      @total_count = @tickets.count
      @total_pages = [ (@total_count.to_f / PER_PAGE).ceil, 1 ].max
      @tickets = @tickets.offset((@page - 1) * PER_PAGE).limit(PER_PAGE)
    end

    def show
      authorize!(@ticket, :show?)
      @comments = policy_scope(@ticket.comments).order(:created_at)
      @comment = @ticket.comments.new
    end

    def new
      @ticket = Ticket.new
      authorize!(@ticket, :create?)
    end

    def create
      @ticket = Ticket.new(ticket_params)
      @ticket.customer = current_user
      authorize!(@ticket, :create?)

      if @ticket.save
        TeamNotificationService.notify_customer_ticket_created(@ticket)
        redirect_to customer_ticket_path(@ticket), notice: "Ticket enviado."
      else
        render :new, status: :unprocessable_entity
      end
    end

    def edit
      authorize!(@ticket, :update?)
    end

    def update
      authorize!(@ticket, :update?)

      if @ticket.update(ticket_params)
        TeamNotificationService.notify_customer_ticket_updated(@ticket)
        redirect_to customer_ticket_path(@ticket), notice: "Ticket alterado."
      else
        render :edit, status: :unprocessable_entity
      end
    end

    def close
      authorize!(@ticket, :close?)

      @ticket.status = :closed
      @ticket.closed_at = Time.current

      if @ticket.save
        respond_to do |format|
          format.turbo_stream
          format.html { redirect_to customer_ticket_path(@ticket), notice: "Ticket validado e fechado." }
        end
      else
        respond_to do |format|
          format.turbo_stream { render :close, status: :unprocessable_entity }
          format.html { redirect_to customer_ticket_path(@ticket), alert: @ticket.errors.full_messages.to_sentence }
        end
      end
    end

    private

    def authenticate_customer_portal!
      return if user_signed_in?

      redirect_to customer_sign_in_path
    end

    def set_ticket
      @ticket = policy_scope(Ticket).find(params[:id])
    end

    def ticket_params
      params.require(:ticket).permit(:title, :description, :priority)
    end

    def ensure_customer!
      return if current_user&.customer?

      render_forbidden
    end

    def apply_status_filter(scope)
      case @status_filter
      when "all"
        scope
      when "open"
        scope.where(status: %i[open in_progress waiting_customer])
      when "resolved"
        scope.where(status: :resolved)
      when "closed"
        scope.where(status: :closed)
      else
        scope.where(status: %i[open in_progress waiting_customer])
      end
    end

    def apply_search(scope)
      return scope if @query.blank?

      scope.where("title ILIKE :q OR description ILIKE :q", q: "%#{@query}%")
    end
  end
end
