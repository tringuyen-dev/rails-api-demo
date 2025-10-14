# Custom exception for RBAC role requirement failures
# Raised when user doesn't have the required role level
#
# Usage:
#   raise InsufficientRoleError.new(:admin, user.role)
#   raise InsufficientRoleError.new([:admin, :moderator], user.role)

class InsufficientRoleError < StandardError
  attr_reader :required_role, :user_role

  def initialize(required_role, user_role)
    @required_role = required_role
    @user_role = user_role

    if required_role.is_a?(Array)
      message = "Forbidden: You do not have permission to perform this action. Required roles: #{required_role.join(', ')}. Your role: #{user_role}"
    else
      message = "Forbidden: You do not have permission to perform this action. Required role: #{required_role}. Your role: #{user_role}"
    end

    super(message)
  end
end
