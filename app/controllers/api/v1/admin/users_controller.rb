# Admin Users Controller
# This is an example controller demonstrating Role-Based Access Control (RBAC)
# Only admins can access these endpoints
#
# This is similar to Laravel's middleware('role:admin')

class Api::V1::Admin::UsersController < ApplicationController
  include Authenticable
  include Authorizable

  # Require authentication for all actions
  before_action :authenticate_request!

  # Require admin role for all actions
  before_action -> { authorize_admin! }

  # GET /api/v1/admin/users
  # List all users (admin only)
  def index
    users = User.all.order(created_at: :desc)

    render json: {
      status: "success",
      data: {
        users: users.map { |u| user_response(u) },
        total: users.count
      }
    }
  end

  # GET /api/v1/admin/users/:id
  # Show specific user details (admin only)
  def show
    user = User.find(params[:id])

    render json: {
      status: "success",
      data: {
        user: user_response(user)
      }
    }
  rescue ActiveRecord::RecordNotFound
    render json: {
      status: "error",
      message: "User not found"
    }, status: :not_found
  end

  # PATCH/PUT /api/v1/admin/users/:id
  # Update user role (admin only)
  #
  # Request body:
  # {
  #   "user": {
  #     "role": "moderator"
  #   }
  # }
  def update
    user = User.find(params[:id])

    if user.update(user_params)
      render json: {
        status: "success",
        message: "User updated successfully",
        data: {
          user: user_response(user)
        }
      }
    else
      render json: {
        status: "error",
        errors: user.errors.full_messages
      }, status: :unprocessable_entity
    end
  rescue ActiveRecord::RecordNotFound
    render json: {
      status: "error",
      message: "User not found"
    }, status: :not_found
  end

  # DELETE /api/v1/admin/users/:id
  # Delete user (admin only)
  def destroy
    user = User.find(params[:id])

    # Prevent admin from deleting themselves
    if user.id == current_user.id
      render json: {
        status: "error",
        message: "You cannot delete your own account"
      }, status: :unprocessable_entity
      return
    end

    user.destroy

    render json: {
      status: "success",
      message: "User deleted successfully"
    }
  rescue ActiveRecord::RecordNotFound
    render json: {
      status: "error",
      message: "User not found"
    }, status: :not_found
  end

  private

  def user_params
    permitted = params.require(:user).permit(:name, :email)

    # Only permit role if explicitly provided and valid
    if params[:user][:role].present?
      permitted[:role] = params[:user][:role]
    end

    permitted
  end

  def user_response(user)
    {
      id: user.id,
      name: user.name,
      email: user.email,
      role: user.role,
      posts_count: user.posts.count,
      created_at: user.created_at,
      updated_at: user.updated_at
    }
  end
end
