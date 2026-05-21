class User < ApplicationRecord
  PASSWORD_COMPLEXITY = /\A(?=.*[A-Za-z])(?=.*\d)(?=.*[^A-Za-z0-9]).{8,}\z/

  # Include default devise modules. Others available are:
  # :confirmable, :lockable, :timeoutable, :trackable and :omniauthable
  devise :database_authenticatable, :registerable,
    :recoverable, :rememberable, :validatable, :confirmable
  enum :role, { customer: 0, agent: 1, admin: 2 }, default: :customer, validate: true

  has_many :created_tickets, class_name: "Ticket", foreign_key: :customer_id, inverse_of: :customer, dependent: :restrict_with_exception
  has_many :assigned_tickets, class_name: "Ticket", foreign_key: :agent_id, inverse_of: :agent, dependent: :nullify
  has_many :comments, class_name: "Comment", foreign_key: :author_id, inverse_of: :author, dependent: :nullify

  normalizes :email, with: ->(value) { value&.strip&.downcase }
  normalizes :username, with: ->(value) { value&.strip&.downcase }
  before_validation :fill_name_from_email, if: -> { name.blank? && email.present? }
  before_validation :fill_username_from_email, if: -> { username.blank? && email.present? }

  validates :name, presence: true
  validates :username, presence: true, uniqueness: true,
                       length: { minimum: 3, maximum: 30 },
                       format: { with: /\A[a-z0-9_\.]+\z/, message: "deve conter apenas letras minusculas, numeros, _ ou ." }
  validates :email, presence: true, uniqueness: true
  validates :password, format: {
    with: PASSWORD_COMPLEXITY,
    message: "deve ter no minimo 8 caracteres, com letra, numero e caractere especial"
  }, allow_nil: true

  private

  def fill_name_from_email
    self.name = email.split("@").first.tr("._", " ").split.map(&:capitalize).join(" ")
  end

  def fill_username_from_email
    self.username = email.split("@").first.downcase.gsub(/[^a-z0-9_.]/, "_")
  end
end
