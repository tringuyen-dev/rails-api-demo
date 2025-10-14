# Custom exception for authorization failures
# Similar to Laravel's AuthorizationException
#
# Usage:
#   raise NotAuthorizedError, "You cannot edit this post"
#   raise NotAuthorizedError.new("Custom message")

class NotAuthorizedError < StandardError
  def initialize(message = "You don't have permission to perform this action")
    super(message)
  end
end
