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
end
