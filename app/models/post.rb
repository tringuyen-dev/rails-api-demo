class Post < ApplicationRecord
  # Associations (like Laravel's hasMany and belongsTo)
  belongs_to :user, optional: true  # optional: true for existing posts without user
  has_many :comments, dependent: :destroy

  # Validations (like Laravel's FormRequest)
  validates :title, presence: true, length: { minimum: 3, maximum: 100 }
  validates :body, presence: true
  # Author is now optional - will be derived from user.name
  validates :author, presence: true, if: -> { user_id.nil? }

  # Scopes (like Laravel's query scopes)
  scope :published, -> { where(published: true) }
  scope :recent, -> { order(created_at: :desc) }

  # Override author method to return user's name if user exists
  # This maintains backward compatibility with existing posts
  def author
    user&.name || read_attribute(:author)
  end

  # Set author from user before validation
  before_validation :set_author_from_user, if: -> { user.present? }

  private

  def set_author_from_user
    self.author = user.name
  end
end
