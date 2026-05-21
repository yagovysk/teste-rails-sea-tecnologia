module Customer
  class CommentsController < ApplicationController
    before_action :authenticate_customer_portal!
    before_action :ensure_customer!
    before_action :set_ticket

    def create
      @comment = @ticket.comments.new(comment_params)
      @comment.author = current_user
      @comment.internal = false

      authorize!(@comment, :create?)

      if @comment.save
        TeamNotificationService.notify_customer_comment_created(@comment)
        @comments = policy_scope(@ticket.comments).order(:created_at)

        respond_to do |format|
          format.turbo_stream
          format.html { redirect_to customer_ticket_path(@ticket), notice: "Comentario enviado." }
        end
      else
        respond_to do |format|
          format.turbo_stream { render :create, status: :unprocessable_entity }
          format.html { redirect_to customer_ticket_path(@ticket), alert: @comment.errors.full_messages.to_sentence }
        end
      end
    end

    private

    def authenticate_customer_portal!
      return if user_signed_in?

      redirect_to customer_sign_in_path
    end

    def set_ticket
      @ticket = policy_scope(Ticket).find(params[:ticket_id])
      authorize!(@ticket, :show?)
    end

    def comment_params
      params.require(:comment).permit(:body)
    end

    def ensure_customer!
      return if current_user&.customer?

      render_forbidden
    end
  end
end
