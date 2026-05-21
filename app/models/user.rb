class User < ApplicationRecord
  # Include default devise modules. Others available are:
  # :confirmable, :lockable, :timeoutable, :trackable and :omniauthable
  devise :database_authenticatable, :registerable,
         :recoverable, :rememberable, :validatable
  enum :role, { customer: 0, agent: 1, admin: 2 }, default: :customer, validate: true

  has_many :created_tickets, class_name: "Ticket", foreign_key: :customer_id, inverse_of: :customer, dependent: :restrict_with_exception
  has_many :assigned_tickets, class_name: "Ticket", foreign_key: :agent_id, inverse_of: :agent, dependent: :nullify
  has_many :comments, class_name: "Comment", foreign_key: :author_id, inverse_of: :author, dependent: :nullify

  normalizes :email, with: ->(value) { value&.strip&.downcase }
  before_validation :fill_name_from_email, if: -> { name.blank? && email.present? }

  validates :name, presence: true
  validates :email, presence: true, uniqueness: true

  private

  def fill_name_from_email
    self.name = email.split("@").first.tr("._", " ").split.map(&:capitalize).join(" ")
  end
end
