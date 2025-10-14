# Using dry-validation gem (most similar to Laravel's Validator)
# First install: gem 'dry-validation'
# Then run: bundle install

# This is a schema-based validation approach like Laravel
# Location: app/contracts/post_contract.rb

# Uncomment below after installing dry-validation gem:

=begin
require 'dry-validation'

class PostContract < Dry::Validation::Contract
  # Define validation schema (like Laravel's rules() method)
  params do
    required(:title).filled(:string, min_size?: 3, max_size?: 100)
    required(:body).filled(:string, min_size?: 10)
    required(:author).filled(:string)
    optional(:published).filled(:bool)
  end

  # Custom validation rules (like Laravel's custom rules)
  rule(:title) do
    spam_words = ['spam', 'click here', 'free money']
    if spam_words.any? { |word| value.downcase.include?(word) }
      key.failure('contains inappropriate content')
    end
  end

  rule(:body, :title) do
    if values[:body] == values[:title]
      key(:body).failure('must be different from title')
    end
  end
end

# Usage in controller:
# contract = PostContract.new
# result = contract.call(params[:post].to_h)
#
# if result.success?
#   post = Post.create(result.to_h)
# else
#   render json: { errors: result.errors.to_h }
# end
=end

# For now, here's a simple custom validator without gems:

class PostContract
  attr_reader :params, :errors

  def initialize(params)
    @params = params
    @errors = {}
  end

  def valid?
    validate_title
    validate_body
    validate_author
    validate_published

    @errors.empty?
  end

  def error_messages
    @errors.values.flatten
  end

  private

  def validate_title
    title = params[:title]

    if title.blank?
      add_error(:title, "can't be blank")
    elsif title.length < 3
      add_error(:title, "is too short (minimum is 3 characters)")
    elsif title.length > 100
      add_error(:title, "is too long (maximum is 100 characters)")
    end

    # Custom validation
    spam_words = [ "spam", "click here", "free money" ]
    if title && spam_words.any? { |word| title.downcase.include?(word) }
      add_error(:title, "contains inappropriate content")
    end
  end

  def validate_body
    body = params[:body]

    if body.blank?
      add_error(:body, "can't be blank")
    elsif body.length < 10
      add_error(:body, "is too short (minimum is 10 characters)")
    end
  end

  def validate_author
    if params[:author].blank?
      add_error(:author, "can't be blank")
    end
  end

  def validate_published
    published = params[:published]
    unless [ true, false, nil ].include?(published)
      add_error(:published, "must be true or false")
    end
  end

  def add_error(field, message)
    @errors[field] ||= []
    @errors[field] << message
  end
end
