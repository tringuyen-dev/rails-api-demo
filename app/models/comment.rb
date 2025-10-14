class Comment < ApplicationRecord
  # Associations (like Laravel's belongsTo)
  belongs_to :post

  # Validations
  validates :body, presence: true
  validates :author, presence: true
end
