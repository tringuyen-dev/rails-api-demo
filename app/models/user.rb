class User < ApplicationRecord
  # Associations (like Laravel's hasMany)
  has_many :posts, dependent: :destroy

  # has_secure_password provides:
  # - password and password_confirmation virtual attributes
  # - authenticate method to verify password
  # - password validations (presence on create, confirmation if set)
  # - stores encrypted password in password_digest column using bcrypt
  has_secure_password

  # Validations
  validates :email, presence: true, uniqueness: true, format: { with: URI::MailTo::EMAIL_REGEXP }
  validates :name, presence: true
  validates :password, length: { minimum: 6 }, if: -> { new_record? || !password.nil? }

  # Callbacks to normalize email before saving
  before_save :downcase_email

  private

  def downcase_email
    self.email = email.downcase
  end
end
