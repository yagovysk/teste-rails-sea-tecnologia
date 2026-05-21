class TicketSlaService
  WARNING_THRESHOLD = 0.2

  def self.state(ticket, at: Time.current)
    return "closed" if ticket.closed?
    return "overdue" if overdue?(ticket, at: at)
    return "on_time" unless ticket.due_at

    remaining = ticket.due_at - at
    total = ticket.due_at - ticket.created_at
    return "warning" if total.positive? && (remaining / total) <= WARNING_THRESHOLD

    "on_time"
  end

  def self.overdue?(ticket, at: Time.current)
    ticket.due_at.present? && ticket.due_at < at && !ticket.closed?
  end
end
