# ExceptionHandler Concern
# Provides centralized error handling for API controllers
# Similar to Laravel's exception handler
#
# Usage:
#   class ApplicationController < ActionController::API
#     include ExceptionHandler
#   end

module ExceptionHandler
  extend ActiveSupport::Concern

  included do
    # Handle ActiveRecord errors
    rescue_from ActiveRecord::RecordNotFound, with: :handle_not_found
    rescue_from ActiveRecord::RecordInvalid, with: :handle_validation_error

    # Handle authorization errors
    rescue_from NotAuthorizedError, with: :handle_not_authorized

    # Handle RBAC errors
    rescue_from InsufficientRoleError, with: :handle_insufficient_role
    rescue_from NotOwnerError, with: :handle_not_owner

    # Catch-all for unexpected errors (should be last)
    # In development: shows detailed error info
    # In production: shows generic error message and logs details
    rescue_from StandardError, with: :handle_standard_error unless Rails.env.development?
  end

  private

  # Handle 404 Not Found errors
  # Raised by: Post.find!(id) or Post.find_by!(...)
  def handle_not_found(exception)
    render json: {
      status: "error",
      message: exception.message || "Record not found"
    }, status: :not_found
  end

  # Handle validation errors (422 Unprocessable Entity)
  # Raised by: @post.save! or @post.update!
  def handle_validation_error(exception)
    render json: {
      status: "error",
      errors: exception.record.errors.full_messages,
      message: "Validation failed"
    }, status: :unprocessable_entity
  end

  # Handle authorization errors (403 Forbidden)
  # Raised by: raise NotAuthorizedError
  def handle_not_authorized(exception)
    render json: {
      status: "error",
      message: exception.message || "You don't have permission to perform this action"
    }, status: :forbidden
  end

  # Handle RBAC insufficient role errors (403 Forbidden)
  # Raised by: authorize_role!, authorize_any_role!, etc.
  def handle_insufficient_role(exception)
    render json: {
      status: "error",
      message: exception.message,
      required_role: exception.required_role,
      your_role: exception.user_role
    }, status: :forbidden
  end

  # Handle ownership errors (403 Forbidden)
  # Raised by: authorize_owner!
  def handle_not_owner(exception)
    render json: {
      status: "error",
      message: exception.message
    }, status: :forbidden
  end

  # Catch-all handler for unexpected errors (500 Internal Server Error)
  # This is only enabled in production (see rescue_from above)
  # In development, Rails' default error page is more useful for debugging
  def handle_standard_error(exception)
    # Log the full error for debugging
    Rails.logger.error("Unhandled exception: #{exception.class}")
    Rails.logger.error(exception.message)
    Rails.logger.error(exception.backtrace.join("\n"))

    # Return generic error message (don't expose internals in production)
    render json: {
      status: "error",
      message: "An unexpected error occurred. Please try again later.",
      error_id: request.request_id # Include request ID for support tracking
    }, status: :internal_server_error
  end
end
