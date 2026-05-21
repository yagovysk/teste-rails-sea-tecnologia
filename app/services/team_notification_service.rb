class TeamNotificationService
  TEAM_ROLES = %i[admin agent].freeze

  def self.notify_customer_account_created(customer)
    recipients = team_emails
    return if recipients.empty?

    TeamNotificationMailer.with(customer: customer, recipients: recipients).customer_account_created.deliver_now
  end

  def self.notify_customer_ticket_created(ticket)
    recipients = recipients_for_ticket(ticket)
    return if recipients.empty?

    TeamNotificationMailer.with(ticket: ticket, recipients: recipients).customer_ticket_created.deliver_now
  end

  def self.notify_customer_ticket_updated(ticket)
    recipients = recipients_for_ticket(ticket)
    return if recipients.empty?

    TeamNotificationMailer.with(ticket: ticket, recipients: recipients).customer_ticket_updated.deliver_now
  end

  def self.notify_customer_comment_created(comment)
    recipients = recipients_for_ticket(comment.ticket)
    return if recipients.empty?

    TeamNotificationMailer.with(comment: comment, recipients: recipients).customer_comment_created.deliver_now
  end

  def self.notify_ticket_sla_alert(ticket, sla_state)
    return unless %w[warning overdue].include?(sla_state)

    recipients = recipients_for_ticket(ticket)
    return if recipients.empty?

    TeamNotificationMailer.with(ticket: ticket, sla_state: sla_state, recipients: recipients).ticket_sla_alert.deliver_now
  end

  def self.recipients_for_ticket(ticket)
    emails = User.where(role: :admin).pluck(:email)

    if ticket.agent_id.present?
      emails << ticket.agent.email
    else
      emails.concat(User.where(role: :agent).pluck(:email))
    end

    emails.uniq
  end

  def self.team_emails
    User.where(role: TEAM_ROLES).pluck(:email).uniq
  end
end
