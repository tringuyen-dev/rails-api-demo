# Service Object Pattern - For complex business logic with validation
# Location: app/services/post_creator_service.rb

class PostCreatorService
  include ActiveModel::Validations

  attr_reader :params, :post, :errors

  # Validations
  validates :title, presence: true, length: { minimum: 3, maximum: 100 }
  validates :body, presence: true, length: { minimum: 10 }
  validates :author, presence: true

  def initialize(params)
    @params = params
    @title = params[:title]
    @body = params[:body]
    @author = params[:author]
    @published = params[:published] || false
    @errors = ActiveModel::Errors.new(self)
  end

  # Main action method
  def call
    return false unless valid?

    # Additional business logic can go here
    # (e.g., sending notifications, logging, etc.)

    create_post
    send_notification if @post.persisted?

    @post.persisted?
  end

  # Public getter for accessing validation attributes
  attr_reader :title, :body, :author, :published

  private

  def create_post
    @post = Post.new(
      title: @title,
      body: @body,
      author: @author,
      published: @published
    )

    unless @post.save
      @post.errors.each do |error|
        errors.add(error.attribute, error.message)
      end
    end
  end

  def send_notification
    # Example: send email, push notification, etc.
    puts "📧 Notification sent for post: #{@post.title}"
  end
end
