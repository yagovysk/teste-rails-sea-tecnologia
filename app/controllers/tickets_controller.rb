class TicketsController < ApplicationController
  before_action :authenticate_user!
  before_action :set_ticket, only: %i[show update destroy assign change_status close]

  def index
    authorize!(Ticket, :index?)
    tickets = policy_scope(Ticket).order(created_at: :desc)

    render json: tickets.as_json(
      only: %i[id title description priority status due_at closed_at customer_id agent_id created_at updated_at],
      methods: [ :sla_state ]
    )
  end

  def show
    authorize!(@ticket, :show?)

    render json: @ticket.as_json(
      only: %i[id title description priority status due_at closed_at customer_id agent_id created_at updated_at],
      methods: [ :sla_state ]
    )
  end

  def create
    ticket = Ticket.new(ticket_params)
    ticket.customer = current_user if current_user.customer?

    authorize!(ticket, :create?)

    if ticket.save
      render json: ticket.as_json(only: %i[id title priority status due_at customer_id agent_id]), status: :created
    else
      render json: { errors: ticket.errors.full_messages }, status: :unprocessable_entity
    end
  end

  def update
    authorize!(@ticket, :update?)

    if @ticket.update(ticket_update_params)
      render json: @ticket.as_json(only: %i[id title description priority status due_at closed_at customer_id agent_id])
    else
      render json: { errors: @ticket.errors.full_messages }, status: :unprocessable_entity
    end
  end

  def assign
    authorize!(@ticket, :assign?)

    assignee_id = params[:agent_id].presence || current_user.id
    assignee = User.find_by(id: assignee_id, role: %i[agent admin])

    return render json: { errors: [ "assignee must be agent or admin" ] }, status: :unprocessable_entity unless assignee

    @ticket.update!(agent: assignee)
    render json: @ticket.as_json(only: %i[id status customer_id agent_id])
  end

  def change_status
    authorize!(@ticket, :change_status?)

    @ticket.status = params.require(:status)
    @ticket.closed_at = Time.current if @ticket.status == "closed"

    if @ticket.save
      render json: @ticket.as_json(only: %i[id status closed_at])
    else
      render json: { errors: @ticket.errors.full_messages }, status: :unprocessable_entity
    end
  end

  def close
    authorize!(@ticket, :close?)

    @ticket.status = :closed
    @ticket.closed_at = Time.current

    if @ticket.save
      render json: @ticket.as_json(only: %i[id status closed_at])
    else
      render json: { errors: @ticket.errors.full_messages }, status: :unprocessable_entity
    end
  end

  def destroy
    authorize!(@ticket, :destroy?)
    @ticket.destroy!
    head :no_content
  end

  private

  def set_ticket
    @ticket = policy_scope(Ticket).find(params[:id])
  end

  def ticket_params
    params.require(:ticket).permit(:title, :description, :priority, :customer_id, :agent_id)
  end

  def ticket_update_params
    params.require(:ticket).permit(:title, :description, :priority, :agent_id)
  end
end
