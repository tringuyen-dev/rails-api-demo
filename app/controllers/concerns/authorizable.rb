# Authorization Concern for Role-Based Access Control (RBAC)
# This module provides authorization functionality to controllers
# Similar to Laravel's authorization gates and policies
#
# Raises exceptions that are caught by ExceptionHandler concern
# This provides centralized error handling and cleaner controller code
#
# Usage in controllers:
#   class Api::V1::Admin::UsersController < ApplicationController
#     include Authenticable
#     include Authorizable
#     before_action :authenticate_request!
#     before_action -> { authorize_role!(:admin) }, only: [:destroy]
#   end

module Authorizable
  extend ActiveSupport::Concern

  # Authorize user has the required role
  # Raises InsufficientRoleError if user doesn't have the role
  #
  # @param required_role [Symbol] The minimum role required (:guest, :user, :moderator, :admin)
  # @raise [InsufficientRoleError] when user lacks required role
  def authorize_role!(required_role)
    # Check authentication first - this should be done by authenticate_request!
    # If we reach here without current_user, the authentication check wasn't done
    raise StandardError, "authorize_role! called without authentication. Use before_action :authenticate_request! first" unless current_user.present?

    unless current_user.has_role?(required_role)
      raise InsufficientRoleError.new(required_role, current_user.role)
    end
  end

  # Authorize user has any of the specified roles
  #
  # @param role_names [Array<Symbol>] Array of acceptable roles
  # @raise [InsufficientRoleError] when user lacks any of the required roles
  def authorize_any_role!(*role_names)
    raise StandardError, "authorize_any_role! called without authentication. Use before_action :authenticate_request! first" unless current_user.present?

    unless current_user.has_any_role?(*role_names)
      raise InsufficientRoleError.new(role_names, current_user.role)
    end
  end

  # Authorize user is admin
  # @raise [InsufficientRoleError] when user is not admin
  def authorize_admin!
    authorize_role!(:admin)
  end

  # Authorize user is at least moderator
  # @raise [InsufficientRoleError] when user is not moderator or admin
  def authorize_moderator!
    authorize_role!(:moderator)
  end

  # Check if current user owns the resource
  # Useful for ensuring users can only modify their own resources
  # Admins bypass this check
  #
  # @param resource [ActiveRecord::Base] The resource to check ownership
  # @param user_key [Symbol] The foreign key that links to user (default: :user_id)
  # @raise [NotOwnerError] when user doesn't own resource and is not admin
  def authorize_owner!(resource, user_key: :user_id)
    raise StandardError, "authorize_owner! called without authentication. Use before_action :authenticate_request! first" unless current_user.present?

    # Admins can access any resource
    return if current_user.admin?

    # Check if user owns the resource
    resource_user_id = resource.public_send(user_key)

    unless resource_user_id == current_user.id
      raise NotOwnerError.new("Forbidden: You can only access your own resources")
    end
  end

  # Check if current user can modify resource
  # Allows owner or moderators/admins to modify
  #
  # @param resource [ActiveRecord::Base] The resource to check
  # @param user_key [Symbol] The foreign key that links to user
  # @raise [NotOwnerError] when user doesn't own resource and is not moderator/admin
  def authorize_owner_or_moderator!(resource, user_key: :user_id)
    raise StandardError, "authorize_owner_or_moderator! called without authentication. Use before_action :authenticate_request! first" unless current_user.present?

    # Moderators and admins can access any resource
    return if current_user.moderator_or_above?

    # Check if user owns the resource
    resource_user_id = resource.public_send(user_key)

    unless resource_user_id == current_user.id
      raise NotOwnerError.new("Forbidden: You can only modify your own resources")
    end
  end

  # Check authorization without raising errors (for conditional logic)
  # Returns boolean instead of raising exceptions
  # Use these for conditional rendering, not for authorization checks
  #
  # @param required_role [Symbol] The role to check
  # @return [Boolean] true if user has the role
  def authorized_role?(required_role)
    current_user.present? && current_user.has_role?(required_role)
  end

  # Check if user has any of the specified roles
  # @param role_names [Array<Symbol>] Array of roles to check
  # @return [Boolean] true if user has any of the roles
  def authorized_any_role?(*role_names)
    current_user.present? && current_user.has_any_role?(*role_names)
  end

  # Check if user owns resource without raising errors
  # @param resource [ActiveRecord::Base] The resource to check
  # @param user_key [Symbol] The foreign key that links to user
  # @return [Boolean] true if user owns the resource or is admin
  def owner?(resource, user_key: :user_id)
    return false unless current_user.present?
    return true if current_user.admin?

    resource.public_send(user_key) == current_user.id
  end
end
