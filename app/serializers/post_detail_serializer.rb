# PostDetailSerializer using jsonapi-serializer gem
# This follows the JSON:API specification format
#
# Documentation: https://github.com/jsonapi-serializer/jsonapi-serializer
class PostDetailSerializer
  include JSONAPI::Serializer

  # Set the type name for JSON:API format
  set_type :post

  # Define which attributes to include in the JSON output
  attributes :id, :title, :body, :author, :published, :created_at, :updated_at

  # Custom attribute for comments with ordering
  # The block receives the post object and you can customize the output
  attribute :comments do |post|
    # Order comments by created_at descending
    post.comments.order(created_at: :desc).map do |comment|
      CommentSerializer.new(comment).serializable_hash[:data][:attributes]
    end
  end
end
