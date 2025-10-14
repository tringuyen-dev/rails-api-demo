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

    # Handle generic errors (optional - for debugging)
    # rescue_from StandardError, with: :handle_standard_error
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

  # Optional: Handle all other errors (for debugging)
  # def handle_standard_error(exception)
  #   Rails.logger.error(exception.full_message)
  #
  #   render json: {
  #     status: "error",
  #     message: "An unexpected error occurred"
  #   }, status: :internal_server_error
  # end
end
