class TicketSlaService
  WARNING_THRESHOLD = 0.2

  def self.state_for(status:, due_at:, created_at:, at: Time.current)
    return "closed" if status.to_s == "closed"
    return "overdue" if due_at.present? && due_at < at
    return "on_time" unless due_at

    remaining = due_at - at
    total = due_at - created_at
    return "warning" if total.positive? && (remaining / total) <= WARNING_THRESHOLD

    "on_time"
  end

  def self.state(ticket, at: Time.current)
    state_for(
      status: ticket.status,
      due_at: ticket.due_at,
      created_at: ticket.created_at,
      at: at
    )
  end

  def self.overdue?(ticket, at: Time.current)
    ticket.due_at.present? && ticket.due_at < at && !ticket.closed?
  end
end
