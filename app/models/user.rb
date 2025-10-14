class User < ApplicationRecord
  # Associations (like Laravel's hasMany)
  has_many :posts, dependent: :destroy

  # has_secure_password provides:
  # - password and password_confirmation virtual attributes
  # - authenticate method to verify password
  # - password validations (presence on create, confirmation if set)
  # - stores encrypted password in password_digest column using bcrypt
  has_secure_password

  # Role-Based Access Control (RBAC)
  # enum stores roles as integers in the database:
  # guest: 0, user: 1, moderator: 2, admin: 3
  # Similar to Laravel's enum casting
  enum :role, { guest: 0, user: 1, moderator: 2, admin: 3 }, default: :user

  # Validations
  validates :email, presence: true, uniqueness: true, format: { with: URI::MailTo::EMAIL_REGEXP }
  validates :name, presence: true
  validates :password, length: { minimum: 6 }, if: -> { new_record? || !password.nil? }

  # Callbacks to normalize email before saving
  before_save :downcase_email

  # Role checking methods
  # These provide convenient boolean methods for role checks

  # Check if user has at least the specified role level
  # Example: user.has_role?(:moderator) returns true for moderator and admin
  def has_role?(role_name)
    User.roles[self.role] >= User.roles[role_name.to_s]
  end

  # Check if user has any of the specified roles
  # Example: user.has_any_role?(:admin, :moderator)
  def has_any_role?(*role_names)
    role_names.any? { |role_name| self.role == role_name.to_s }
  end

  # Check if user is at least a moderator (moderator or admin)
  def moderator_or_above?
    has_role?(:moderator)
  end

  # Check if user is admin
  def admin?
    super # Uses enum-generated admin? method
  end

  private

  def downcase_email
    self.email = email.downcase
  end
end
