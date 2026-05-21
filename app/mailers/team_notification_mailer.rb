class TeamNotificationMailer < ApplicationMailer
  def customer_account_created
    @customer = params[:customer]

    mail(
      to: params[:recipients],
      subject: "Conta criada com sucesso: #{@customer.name}"
    )
  end

  def customer_ticket_created
    @ticket = params[:ticket]

    mail(
      to: params[:recipients],
      subject: "Ticket enviado pelo cliente ##{@ticket.id}"
    )
  end

  def customer_ticket_updated
    @ticket = params[:ticket]

    mail(
      to: params[:recipients],
      subject: "Ticket alterado pelo cliente ##{@ticket.id}"
    )
  end

  def customer_comment_created
    @comment = params[:comment]
    @ticket = @comment.ticket

    mail(
      to: params[:recipients],
      subject: "Comentario enviado pelo cliente no ticket ##{@ticket.id}"
    )
  end

  def ticket_sla_alert
    @ticket = params[:ticket]
    @sla_state = params[:sla_state]

    subject_state = @sla_state == "overdue" ? "SLA estourado" : "SLA em alerta"

    mail(
      to: params[:recipients],
      subject: "#{subject_state} no ticket ##{@ticket.id}"
    )
  end
end
