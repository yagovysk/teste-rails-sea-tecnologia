class SlaCalculator
  SLA_HOURS = {
    "low" => 72,
    "medium" => 24,
    "high" => 8,
    "urgent" => 4
  }.freeze

  def self.deadline_for(priority:, from_time: Time.current)
    hours = SLA_HOURS.fetch(priority.to_s)
    from_time + hours.hours
  end

  def self.remaining_seconds(ticket, at: Time.current)
    return nil unless ticket.due_at

    (ticket.due_at - at).to_i
  end
end
