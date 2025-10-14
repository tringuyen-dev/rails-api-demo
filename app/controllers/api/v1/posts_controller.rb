class Api::V1::PostsController < ApplicationController
  include Authenticable

  # Like Laravel's __construct with Model injection
  before_action :set_post, only: [ :show, :update, :destroy ]

  # Require authentication for write operations (like Laravel middleware)
  before_action :authenticate_request!, except: [ :index, :show ]

  # Require authorization - only owner can update/delete (like Laravel policies)
  before_action :authorize_post_owner!, only: [ :update, :destroy ]

  # GET /api/v1/posts
  # Like Laravel's index() method
  def index
    @posts = Post.includes(:comments).recent

    render json: {
      status: "success",
      data: @posts.map { |post| PostListSerializer.new(post).as_json }
    }
  end

  # GET /api/v1/posts/:id
  # Like Laravel's show($id) method
  def show
    # Using jsonapi-serializer gem
    # It returns a hash with JSON:API format, we extract just the attributes
    serialized_post = PostDetailSerializer.new(@post).serializable_hash

    render json: {
      status: "success",
      data: serialized_post[:data][:attributes]
    }
  end

  # POST /api/v1/posts
  # Like Laravel's store(Request $request) method
  def create
    # Build post associated with current user (like Laravel's $user->posts()->create())
    @post = current_user.posts.build(post_params)

    # save! raises ActiveRecord::RecordInvalid if validation fails
    # Error is caught by ExceptionHandler concern
    @post.save!

    render json: {
      status: "success",
      message: "Post created successfully",
      data: @post
    }, status: :created
  end

  # PATCH/PUT /api/v1/posts/:id
  # Like Laravel's update(Request $request, $id) method
  def update
    # update! raises ActiveRecord::RecordInvalid if validation fails
    @post.update!(post_params)

    render json: {
      status: "success",
      message: "Post updated successfully",
      data: @post
    }
  end

  # DELETE /api/v1/posts/:id
  # Like Laravel's destroy($id) method
  def destroy
    @post.destroy
    render json: {
      status: "success",
      message: "Post deleted successfully"
    }
  end

  private

  # Like Laravel's findOrFail() or Symfony's findOr404()
  def set_post
    # find raises ActiveRecord::RecordNotFound if not found
    # Error is caught by ExceptionHandler concern
    @post = Post.find(params[:id])
  end

  # Authorization check - ensure user owns the post
  # Like Laravel's authorize() or policies
  def authorize_post_owner!
    # Raise custom exception if not authorized
    # Error is caught by ExceptionHandler concern
    raise NotAuthorizedError unless @post.user_id == current_user.id
  end

  # Strong parameters (like Laravel's Request validation)
  # This is Rails' way of preventing mass assignment
  # Note: :author is removed - it's automatically set from user.name
  def post_params
    params.require(:post).permit(:title, :body, :published)
  end
end
