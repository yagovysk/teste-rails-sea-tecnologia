module Agent
  class CommentsController < ApplicationController
    before_action :authenticate_agent_portal!
    before_action :ensure_agent_or_admin!
    before_action :set_ticket

    def create
      @comment = @ticket.comments.new(comment_params)
      @comment.author = current_user

      authorize!(@comment, :create?)

      if @comment.save
        @comments = policy_scope(@ticket.comments).order(:created_at)

        respond_to do |format|
          format.turbo_stream
          format.html { redirect_to agent_ticket_path(@ticket), notice: "Comentario enviado." }
        end
      else
        respond_to do |format|
          format.turbo_stream { render :create, status: :unprocessable_entity }
          format.html { redirect_to agent_ticket_path(@ticket), alert: @comment.errors.full_messages.to_sentence }
        end
      end
    end

    private

    def authenticate_agent_portal!
      return if user_signed_in?

      redirect_to agent_sign_in_path
    end

    def set_ticket
      @ticket = policy_scope(Ticket).find(params[:ticket_id])
      authorize!(@ticket, :show?)
    end

    def comment_params
      params.require(:comment).permit(:body, :internal)
    end

    def ensure_agent_or_admin!
      return if current_user&.agent? || current_user&.admin?

      render_forbidden
    end
  end
end
