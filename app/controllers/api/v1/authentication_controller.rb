# Authentication Controller
# Handles user signup, login, and token management
# Similar to Laravel's AuthController with JWT

class Api::V1::AuthenticationController < ApplicationController
  include Authenticable

  # Allow accessing current user info only when authenticated
  before_action :authenticate_request!, only: [ :me ]

  # POST /api/v1/auth/signup
  # Register a new user
  #
  # Request body:
  # {
  #   "user": {
  #     "name": "John Doe",
  #     "email": "john@example.com",
  #     "password": "password123",
  #     "password_confirmation": "password123"
  #   }
  # }
  def signup
    user = User.new(signup_params)

    if user.save
      # Generate JWT token for the new user (include role for RBAC)
      token = JsonWebToken.encode(user_id: user.id, role: user.role)

      render json: {
        status: "success",
        message: "User created successfully",
        data: {
          user: user_response(user),
          token: token
        }
      }, status: :created
    else
      render json: {
        status: "error",
        errors: user.errors.full_messages
      }, status: :unprocessable_entity
    end
  end

  # POST /api/v1/auth/login
  # Authenticate user and return JWT token
  #
  # Request body:
  # {
  #   "email": "john@example.com",
  #   "password": "password123"
  # }
  def login
    user = User.find_by(email: params[:email]&.downcase)

    # authenticate method is provided by has_secure_password
    # It compares the provided password with the stored password_digest
    if user&.authenticate(params[:password])
      # Generate JWT token (include role for RBAC)
      token = JsonWebToken.encode(user_id: user.id, role: user.role)

      render json: {
        status: "success",
        message: "Login successful",
        data: {
          user: user_response(user),
          token: token
        }
      }
    else
      render json: {
        status: "error",
        message: "Invalid email or password"
      }, status: :unauthorized
    end
  end

  # GET /api/v1/auth/me
  # Get current authenticated user information
  #
  # Headers:
  #   Authorization: Bearer <token>
  def me
    render json: {
      status: "success",
      data: {
        user: user_response(current_user)
      }
    }
  end

  private

  # Strong parameters for signup
  def signup_params
    params.require(:user).permit(:name, :email, :password, :password_confirmation)
  end

  # Format user response (exclude sensitive data)
  def user_response(user)
    {
      id: user.id,
      name: user.name,
      email: user.email,
      role: user.role,
      created_at: user.created_at,
      updated_at: user.updated_at
    }
  end
end
