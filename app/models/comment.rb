class Comment < ApplicationRecord
  belongs_to :ticket
  belongs_to :author, class_name: "User", inverse_of: :comments

  validates :body, presence: true, length: { maximum: 4_000 }
end
