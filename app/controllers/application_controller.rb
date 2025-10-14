class ApplicationController < ActionController::API
  # Include centralized exception handling (like Laravel's exception handler)
  include ExceptionHandler
end
