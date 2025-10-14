# Authentication Concern
# This module provides authentication functionality to controllers
# Similar to Laravel's middleware for JWT authentication
#
# Usage in controllers:
#   class Api::V1::PostsController < ApplicationController
#     include Authenticable
#     before_action :authenticate_request!, only: [:create, :update, :destroy]
#   end

module Authenticable
  extend ActiveSupport::Concern

  included do
    # Make current_user available as a helper method in controllers
    attr_reader :current_user
  end

  # Authenticate the request by validating JWT token
  # Sets @current_user if token is valid
  # Returns error response if authentication fails
  def authenticate_request!
    header = request.headers["Authorization"]

    if header.blank?
      render json: { status: "error", message: "Missing authorization token" }, status: :unauthorized
      return
    end

    # Extract token from "Bearer <token>" format
    token = header.split(" ").last

    # Decode the token
    decoded = JsonWebToken.decode(token)

    if decoded.nil?
      render json: { status: "error", message: "Invalid or expired token" }, status: :unauthorized
      return
    end

    # Find user from decoded token
    @current_user = User.find_by(id: decoded[:user_id])

    if @current_user.nil?
      render json: { status: "error", message: "User not found" }, status: :unauthorized
    end
  rescue ActiveRecord::RecordNotFound
    render json: { status: "error", message: "User not found" }, status: :unauthorized
  end

  # Optional: Check if user is authenticated (returns boolean)
  def authenticated?
    current_user.present?
  end

  # Optional: Get current user from token without raising errors
  def current_user_from_token
    header = request.headers["Authorization"]
    return nil if header.blank?

    token = header.split(" ").last
    decoded = JsonWebToken.decode(token)
    return nil if decoded.nil?

    User.find_by(id: decoded[:user_id])
  rescue
    nil
  end
end
