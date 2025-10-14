class CommentSerializer
  include JSONAPI::Serializer

  attributes :id, :body, :author, :created_at, :updated_at
  belongs_to :post, serializer: PostDetailSerializer
end
