# Custom exception for resource ownership failures
# Raised when user tries to access a resource they don't own
#
# Usage:
#   raise NotOwnerError
#   raise NotOwnerError.new("You can only edit your own posts")

class NotOwnerError < StandardError
  def initialize(message = "Forbidden: You can only access your own resources")
    super(message)
  end
end
