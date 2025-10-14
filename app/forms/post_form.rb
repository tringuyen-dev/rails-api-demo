# Form Object Pattern - Similar to Laravel's FormRequest
# Location: app/forms/post_form.rb

class PostForm
  include ActiveModel::Model
  include ActiveModel::Validations

  # Define attributes (like DTO properties)
  attr_accessor :title, :body, :author, :published

  # Validations (like Laravel's rules() method)
  validates :title, presence: true, length: { minimum: 3, maximum: 100 }
  validates :body, presence: true, length: { minimum: 10 }
  validates :author, presence: true
  validates :published, inclusion: { in: [ true, false ] }

  # Custom validation
  validate :title_must_not_contain_spam

  # Initialize from params (like Laravel's validated() method)
  def initialize(params = {})
    @title = params[:title]
    @body = params[:body]
    @author = params[:author]
    @published = params[:published] || false
  end

  # Save method - creates/updates the Post
  def save
    return false unless valid?

    post = Post.new(attributes)
    post.save
  end

  def update(post)
    return false unless valid?

    post.update(attributes)
  end

  # Return attributes hash (like Laravel's validated())
  def attributes
    {
      title: title,
      body: body,
      author: author,
      published: published
    }
  end

  private

  def title_must_not_contain_spam
    spam_words = [ "spam", "click here", "free money" ]
    if spam_words.any? { |word| title&.downcase&.include?(word) }
      errors.add(:title, "contains inappropriate content")
    end
  end
end
