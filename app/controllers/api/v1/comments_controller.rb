class Api::V1::CommentsController < ApplicationController
  before_action :set_post
  before_action :set_comment, only: [ :update, :destroy ]

  # GET /api/v1/posts/:post_id/comments
  def index
    @comments = @post.comments.order(created_at: :desc)

    render json: {
      status: "success",
      data: @comments.map { |comment| CommentSerializer.new(comment).serializable_hash[:data][:attributes] }
    }
  end

  # POST /api/v1/posts/:post_id/comments
  def create
    @comment = @post.comments.build(comment_params)

    if @comment.save
      render json: {
        status: "success",
        message: "Comment created successfully",
        data: CommentSerializer.new(@comment).serializable_hash[:data][:attributes]
      }, status: :created
    else
      render json: {
        status: "error",
        errors: @comment.errors.full_messages
      }, status: :unprocessable_entity
    end
  end

  # PATCH/PUT /api/v1/posts/:post_id/comments/:id
  def update
    if @comment.update(comment_params)
      render json: {
        status: "success",
        message: "Comment updated successfully",
        data: CommentSerializer.new(@comment).serializable_hash[:data][:attributes]
      }
    else
      render json: {
        status: "error",
        errors: @comment.errors.full_messages
      }, status: :unprocessable_entity
    end
  end

  # DELETE /api/v1/posts/:post_id/comments/:id
  def destroy
    @comment.destroy
    render json: {
      status: "success",
      message: "Comment deleted successfully"
    }
  end

  private

  def set_post
    @post = Post.find(params[:post_id])
  rescue ActiveRecord::RecordNotFound
    render json: {
      status: "error",
      message: "Post not found"
    }, status: :not_found
  end

  def set_comment
    @comment = @post.comments.find(params[:id])
  rescue ActiveRecord::RecordNotFound
    render json: {
      status: "error",
      message: "Comment not found"
    }, status: :not_found
  end

  def comment_params
    params.require(:comment).permit(:body, :author)
  end
end
