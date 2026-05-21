class Ticket < ApplicationRecord
  enum :priority, { low: 0, medium: 1, high: 2, urgent: 3 }, default: :medium, validate: true
  enum :status, {
    open: 0,
    in_progress: 1,
    waiting_customer: 2,
    resolved: 3,
    closed: 4
  }, default: :open, validate: true

  STATUS_TRANSITIONS = {
    "open" => %w[in_progress],
    "in_progress" => %w[waiting_customer resolved],
    "waiting_customer" => %w[in_progress],
    "resolved" => %w[closed in_progress],
    "closed" => []
  }.freeze

  belongs_to :customer, class_name: "User", inverse_of: :created_tickets
  belongs_to :agent, class_name: "User", inverse_of: :assigned_tickets, optional: true
  has_many :comments, dependent: :destroy

  before_validation :assign_due_at, on: :create
  after_update_commit :notify_customer_status_change, if: :saved_change_to_status?
  after_commit :notify_team_sla_alert, on: [ :create, :update ]

  validates :title, presence: true, length: { maximum: 160 }
  validates :description, presence: true
  validate :validate_status_transition, if: -> { persisted? && will_save_change_to_status? }

  scope :overdue, -> { where("due_at < ? AND status != ?", Time.current, statuses[:closed]) }

  def overdue?
    TicketSlaService.overdue?(self)
  end

  def sla_state
    TicketSlaService.state(self)
  end

  private

  def assign_due_at
    self.due_at ||= SlaCalculator.deadline_for(priority: priority)
  end

  def validate_status_transition
    previous_status, next_status = status_change_to_be_saved
    allowed = STATUS_TRANSITIONS.fetch(previous_status, [])
    return if allowed.include?(next_status)

    errors.add(:status, "transition from #{previous_status} to #{next_status} is not allowed")
  end

  def notify_customer_status_change
    TicketMailer.with(
      ticket: self,
      previous_status: status_before_last_save,
      current_status: status
    ).status_changed.deliver_now
  end

  def notify_team_sla_alert
    return unless sla_relevant_change?

    current_state = sla_state
    return unless %w[warning overdue].include?(current_state)
    return if current_state == previous_sla_state_for_notification

    TeamNotificationService.notify_ticket_sla_alert(self, current_state)
  end

  def sla_relevant_change?
    previous_changes.key?("status") || previous_changes.key?("due_at") || previous_changes.key?("closed_at") || previous_changes.key?("created_at")
  end

  def previous_sla_state_for_notification
    previous_status = previous_changes.fetch("status", [ status, status ]).first
    previous_due_at = previous_changes.fetch("due_at", [ due_at, due_at ]).first
    previous_created_at = previous_changes.fetch("created_at", [ created_at, created_at ]).first

    TicketSlaService.state_for(
      status: previous_status,
      due_at: previous_due_at,
      created_at: previous_created_at || created_at,
      at: Time.current
    )
  end
end
