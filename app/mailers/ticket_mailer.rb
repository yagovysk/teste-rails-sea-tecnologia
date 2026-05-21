class TicketMailer < ApplicationMailer
  def status_changed
    @ticket = params[:ticket]
    @previous_status = params[:previous_status]
    @current_status = params[:current_status]

    mail(
      to: @ticket.customer.email,
      subject: "Atualizacao do ticket ##{@ticket.id}: #{@current_status.to_s.humanize}"
    )
  end
end
