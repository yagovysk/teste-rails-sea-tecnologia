class CommentsController < ApplicationController
  before_action :authenticate_user!
  before_action :set_ticket
  before_action :set_comment, only: %i[show update destroy]

  def index
    authorize!(@ticket, :show?)
    comments = policy_scope(@ticket.comments).order(:created_at)

    render json: comments.as_json(only: %i[id body internal ticket_id author_id created_at updated_at])
  end

  def show
    authorize!(@comment, :show?)
    render json: @comment.as_json(only: %i[id body internal ticket_id author_id created_at updated_at])
  end

  def create
    comment = @ticket.comments.new(comment_params.merge(author: current_user))
    authorize!(comment, :create?)

    if comment.save
      render json: comment.as_json(only: %i[id body internal ticket_id author_id]), status: :created
    else
      render json: { errors: comment.errors.full_messages }, status: :unprocessable_entity
    end
  end

  def update
    authorize!(@comment, :update?)

    if @comment.update(comment_params)
      render json: @comment.as_json(only: %i[id body internal ticket_id author_id])
    else
      render json: { errors: @comment.errors.full_messages }, status: :unprocessable_entity
    end
  end

  def destroy
    authorize!(@comment, :destroy?)
    @comment.destroy!
    head :no_content
  end

  private

  def set_ticket
    @ticket = policy_scope(Ticket).find(params[:ticket_id])
  end

  def set_comment
    @comment = policy_scope(@ticket.comments).find(params[:id])
  end

  def comment_params
    params.require(:comment).permit(:body, :internal)
  end
end
