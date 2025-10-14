# PostListSerializer with Ruby conventions and best practices
class PostListSerializer
  def initialize(post)
    @post = post
  end

  # Use snake_case for Ruby method parameters
  def as_json(include_body: false)
    # Use descriptive variable names in snake_case
    result = {
      id: @post.id,
      title: @post.title,
      author: @post.author,
      published: @post.published,
      created_at: @post.created_at,
      updated_at: @post.updated_at,  # Added for consistency
      comments_count: comments_count
    }

    # Conditionally include body
    result[:body] = @post.body if include_body

    result
  end

  private

  # Extract to method for clarity and flexibility
  def comments_count
    # Use .size instead of .count to avoid extra SQL query
    # if comments are already loaded with includes(:comments)
    @post.comments.size
  end
end

# Usage examples:
#
# # Basic usage (no body)
# PostListSerializer.new(post).as_json
# => { id: 1, title: "...", comments_count: 5 }
#
# # With body
# PostListSerializer.new(post).as_json(include_body: true)
# => { id: 1, title: "...", body: "...", comments_count: 5 }
