# Example Controller using Form Object
# This demonstrates the Laravel FormRequest pattern in Rails

class Api::V1::PostsWithFormController < ApplicationController
  before_action :set_post, only: [ :show, :update, :destroy ]

  # GET /api/v1/posts
  def index
    @posts = Post.includes(:comments).recent

    render json: {
      status: "success",
      data: @posts.as_json(include: :comments)
    }
  end

  # GET /api/v1/posts/:id
  def show
    render json: {
      status: "success",
      data: @post.as_json(include: :comments)
    }
  end

  # POST /api/v1/posts
  # Using Form Object instead of Strong Parameters
  def create
    # Initialize form with params (like Laravel's FormRequest)
    form = PostForm.new(post_params)

    # Validate and save (like Laravel's validated())
    if form.valid? && form.save
      render json: {
        status: "success",
        message: "Post created successfully",
        data: form.attributes
      }, status: :created
    else
      # Return validation errors (like Laravel's validator->errors())
      render json: {
        status: "error",
        errors: form.errors.full_messages
      }, status: :unprocessable_entity
    end
  end

  # PATCH/PUT /api/v1/posts/:id
  def update
    form = PostForm.new(post_params)

    if form.valid? && form.update(@post)
      render json: {
        status: "success",
        message: "Post updated successfully",
        data: @post
      }
    else
      render json: {
        status: "error",
        errors: form.errors.full_messages
      }, status: :unprocessable_entity
    end
  end

  # DELETE /api/v1/posts/:id
  def destroy
    @post.destroy
    render json: {
      status: "success",
      message: "Post deleted successfully"
    }
  end

  private

  def set_post
    @post = Post.find(params[:id])
  rescue ActiveRecord::RecordNotFound
    render json: {
      status: "error",
      message: "Post not found"
    }, status: :not_found
  end

  # Still use strong parameters for security
  def post_params
    params.require(:post).permit(:title, :body, :author, :published)
  end
end
