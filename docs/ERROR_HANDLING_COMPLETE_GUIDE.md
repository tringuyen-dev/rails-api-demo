# Complete Error Handling Guide

Comprehensive guide to error handling in this Rails API application, covering both expected and unexpected errors.

---

## Table of Contents

- [Overview](#overview)
- [Rails Default Behavior](#rails-default-behavior)
- [Custom Exception Handler](#custom-exception-handler)
- [Catch-All Handler](#catch-all-handler)
- [Error Response Formats](#error-response-formats)
- [Development vs Production](#development-vs-production)
- [Best Practices](#best-practices)

---

## Overview

This application uses a **layered exception handling approach**:

1. **Specific handlers** → Catch known errors (ActiveRecord, RBAC, etc.)
2. **Catch-all handler** → Catch unexpected errors in production
3. **Rails default** → Provides detailed debugging in development

```
Request → Controller
    ↓
Exception raised
    ↓
ExceptionHandler tries specific handlers
    ↓
If no match → Catch-all handler (production only)
    ↓
If still no match → Rails default error page
```

---

## Rails Default Behavior

### What Rails Does Automatically

Rails has built-in exception handling that works differently based on environment:

#### Development Mode

```ruby
# config/environments/development.rb
config.consider_all_requests_local = true
```

When an unhandled exception occurs, Rails returns:

**Response:**
```json
{
  "status": 500,
  "error": "Internal Server Error",
  "exception": "#<StandardError: This is a standard error>",
  "traces": {
    "Application Trace": [...],
    "Framework Trace": [...],
    "Full Trace": [...]
  }
}
```

This is **extremely useful for debugging** but **should never be exposed in production**.

#### Production Mode

```ruby
# config/environments/production.rb
config.consider_all_requests_local = false
```

When an unhandled exception occurs, Rails returns:

**Response:**
```json
{
  "status": 500,
  "error": "Internal Server Error"
}
```

No stack trace, no details. Just a generic 500 error.

### Problems with Rails Default

1. **In production**: Generic message isn't helpful for users or support
2. **No logging**: You don't know what went wrong without checking logs manually
3. **No tracking**: Can't correlate user reports with specific errors
4. **Not consistent**: Format differs from your custom error responses

---

## Custom Exception Handler

Our `ExceptionHandler` concern provides centralized, consistent error handling.

### Architecture

```ruby
# app/controllers/concerns/exception_handler.rb
module ExceptionHandler
  extend ActiveSupport::Concern

  included do
    # Specific error handlers (always enabled)
    rescue_from ActiveRecord::RecordNotFound, with: :handle_not_found
    rescue_from ActiveRecord::RecordInvalid, with: :handle_validation_error
    rescue_from NotAuthorizedError, with: :handle_not_authorized
    rescue_from InsufficientRoleError, with: :handle_insufficient_role
    rescue_from NotOwnerError, with: :handle_not_owner

    # Catch-all handler (production only)
    rescue_from StandardError, with: :handle_standard_error unless Rails.env.development?
  end
end
```

### Handler Precedence

Rails processes `rescue_from` in **reverse order** (last to first):

```ruby
rescue_from StandardError            # Catches everything (broadest)
rescue_from ActiveRecord::RecordNotFound  # More specific
rescue_from InsufficientRoleError    # Very specific
```

**Execution order:**
1. Check `InsufficientRoleError` first (most specific)
2. Then `ActiveRecord::RecordNotFound`
3. Finally `StandardError` (most general)

This means **specific handlers always take precedence** over the catch-all.

---

## Catch-All Handler

### Purpose

The catch-all handler (`rescue_from StandardError`) catches **unexpected errors** that aren't explicitly handled.

### Why Only in Production?

```ruby
rescue_from StandardError, with: :handle_standard_error unless Rails.env.development?
```

**In development:**
- We want to see full stack traces
- Rails' default error page is more helpful
- We want to know immediately when something breaks

**In production:**
- We want consistent JSON responses
- We want to log errors for monitoring
- We want to hide internal details from users
- We want to provide helpful error tracking

### Implementation

```ruby
def handle_standard_error(exception)
  # Log the full error for debugging
  Rails.logger.error("Unhandled exception: #{exception.class}")
  Rails.logger.error(exception.message)
  Rails.logger.error(exception.backtrace.join("\n"))

  # Return generic error message (don't expose internals)
  render json: {
    status: "error",
    message: "An unexpected error occurred. Please try again later.",
    error_id: request.request_id # For support tracking
  }, status: :internal_server_error
end
```

### Key Features

1. **Logs everything** → Check logs to see what went wrong
2. **Generic message** → Don't expose internals to users
3. **Request ID** → Users can provide this for support
4. **Consistent format** → Matches other error responses

---

## Error Response Formats

All error responses follow a consistent format:

### 404 Not Found

```json
{
  "status": "error",
  "message": "Couldn't find Post with 'id'=999"
}
```

### 422 Unprocessable Entity (Validation)

```json
{
  "status": "error",
  "message": "Validation failed",
  "errors": [
    "Email can't be blank",
    "Password is too short (minimum is 6 characters)"
  ]
}
```

### 401 Unauthorized (Authentication)

```json
{
  "status": "error",
  "message": "Invalid or expired token"
}
```

### 403 Forbidden (Authorization)

```json
{
  "status": "error",
  "message": "Forbidden: You do not have permission to perform this action. Required role: admin. Your role: user",
  "required_role": "admin",
  "your_role": "user"
}
```

### 500 Internal Server Error (Unexpected)

**Development:**
```json
{
  "status": 500,
  "error": "Internal Server Error",
  "exception": "#<StandardError: Something went wrong>",
  "traces": { ... }
}
```

**Production:**
```json
{
  "status": "error",
  "message": "An unexpected error occurred. Please try again later.",
  "error_id": "0a1b2c3d-4e5f-6789-abcd-ef0123456789"
}
```

---

## Development vs Production

### Development Environment

**Goal:** Fast debugging and development

**Behavior:**
- ✅ Catch specific errors (404, validation, auth, etc.)
- ❌ Don't catch StandardError
- ✅ Let Rails show detailed error pages
- ✅ See full stack traces in browser

**Example:**
```ruby
# This raises StandardError
def my_action
  raise StandardError, "Something broke"
end

# Development response:
# Full Rails error page with:
# - Exception class and message
# - Full stack trace
# - Request parameters
# - Environment variables
```

### Production Environment

**Goal:** Security and consistent user experience

**Behavior:**
- ✅ Catch specific errors (404, validation, auth, etc.)
- ✅ Catch StandardError (unexpected errors)
- ✅ Log everything to Rails logger
- ✅ Return generic, safe error messages
- ❌ Never expose stack traces or internals

**Example:**
```ruby
# Same action raises StandardError
def my_action
  raise StandardError, "Something broke"
end

# Production response:
{
  "status": "error",
  "message": "An unexpected error occurred. Please try again later.",
  "error_id": "abc123..."
}

# Logs contain:
# ERROR -- : Unhandled exception: StandardError
# ERROR -- : Something broke
# ERROR -- : [full stack trace]
```

---

## Should You Add a Catch-All Handler?

### Answer: **Yes, but only in production**

Here's the reasoning:

### ✅ Reasons to Add Catch-All

1. **Security** → Don't expose stack traces in production
2. **Consistency** → All errors return same JSON format
3. **Monitoring** → Log unexpected errors for alerting
4. **User Experience** → Better error messages
5. **Support** → Include error_id for tracking

### ❌ Reasons NOT to Add in Development

1. **Debugging** → Rails' error page is more useful
2. **Speed** → See errors immediately in browser
3. **Information** → Get full context without checking logs
4. **Development** → Want to know immediately when something breaks

### The Best of Both Worlds

```ruby
# Only in production
rescue_from StandardError, with: :handle_standard_error unless Rails.env.development?
```

This gives you:
- **Development**: Full Rails debugging experience
- **Production**: Professional error handling

---

## Best Practices

### 1. Order Handlers from Specific to General

```ruby
# ✅ Good - Specific first
rescue_from InsufficientRoleError, with: :handle_insufficient_role
rescue_from NotAuthorizedError, with: :handle_not_authorized
rescue_from StandardError, with: :handle_standard_error

# ❌ Bad - General first (would catch everything)
rescue_from StandardError, with: :handle_standard_error
rescue_from InsufficientRoleError, with: :handle_insufficient_role  # Never reached!
```

### 2. Always Log Unexpected Errors

```ruby
# ✅ Good
def handle_standard_error(exception)
  Rails.logger.error("Unhandled exception: #{exception.class}")
  Rails.logger.error(exception.message)
  Rails.logger.error(exception.backtrace.join("\n"))

  render json: { error: "Something went wrong" }, status: 500
end

# ❌ Bad - Swallowing errors silently
def handle_standard_error(exception)
  render json: { error: "Something went wrong" }, status: 500
end
```

### 3. Don't Expose Internals in Production

```ruby
# ✅ Good
render json: {
  status: "error",
  message: "An unexpected error occurred",
  error_id: request.request_id
}, status: :internal_server_error

# ❌ Bad - Exposes internals
render json: {
  status: "error",
  exception_class: exception.class.name,
  exception_message: exception.message,
  backtrace: exception.backtrace
}, status: :internal_server_error
```

### 4. Provide Error IDs for Support

```ruby
render json: {
  status: "error",
  message: "An unexpected error occurred. Please contact support with error ID: #{request.request_id}",
  error_id: request.request_id
}, status: :internal_server_error
```

Users can provide this ID, and you can search logs:

```bash
# Find in logs
grep "abc-123-def-456" production.log
```

### 5. Use Exception Notification Gems

For production monitoring:

```ruby
# Gemfile
gem 'exception_notification'
gem 'sentry-ruby'  # or Rollbar, Airbrake, etc.
```

These services automatically capture unhandled exceptions and send notifications.

### 6. Create Specific Error Classes

```ruby
# ✅ Good - Specific error classes
class InsufficientRoleError < StandardError; end
class NotOwnerError < StandardError; end

raise InsufficientRoleError.new(:admin, user.role)

# ❌ Bad - Generic errors
raise StandardError, "User doesn't have admin role"
```

### 7. Test Your Error Handling

```ruby
# spec/requests/error_handling_spec.rb
RSpec.describe "Error Handling" do
  it "returns 500 for unexpected errors" do
    allow_any_instance_of(Api::V1::PostsController).to receive(:index).and_raise(StandardError)

    get "/api/v1/posts"

    expect(response).to have_http_status(:internal_server_error)
    expect(JSON.parse(response.body)["status"]).to eq("error")
  end
end
```

---

## Laravel Comparison

### Laravel Exception Handler

```php
// app/Exceptions/Handler.php
class Handler extends ExceptionHandler
{
    public function register()
    {
        // Specific errors
        $this->renderable(function (ModelNotFoundException $e, $request) {
            return response()->json(['error' => 'Resource not found'], 404);
        });

        $this->renderable(function (AuthorizationException $e, $request) {
            return response()->json(['error' => 'Forbidden'], 403);
        });

        // Catch-all (automatically handled by Laravel)
        $this->reportable(function (Throwable $e) {
            // Log to monitoring service
        });
    }
}
```

Laravel **always** has a catch-all handler. In production, it returns generic errors by default.

### Rails Equivalent (This App)

```ruby
# app/controllers/concerns/exception_handler.rb
module ExceptionHandler
  included do
    # Specific errors
    rescue_from ActiveRecord::RecordNotFound, with: :handle_not_found
    rescue_from NotAuthorizedError, with: :handle_not_authorized

    # Catch-all (production only)
    rescue_from StandardError, with: :handle_standard_error unless Rails.env.development?
  end
end
```

Both frameworks follow the same pattern:
1. Handle specific errors with custom responses
2. Catch all other errors with generic response
3. Log everything for monitoring

---

## Summary

### Do You Need a Catch-All Handler?

**Yes, for production:**
- ✅ Provides consistent error format
- ✅ Logs unexpected errors
- ✅ Hides internals from users
- ✅ Enables error tracking

**No, for development:**
- ❌ Rails' default is more useful for debugging
- ❌ You want immediate, detailed feedback

### Recommended Setup

```ruby
module ExceptionHandler
  included do
    # Specific handlers (always active)
    rescue_from ActiveRecord::RecordNotFound, with: :handle_not_found
    rescue_from ActiveRecord::RecordInvalid, with: :handle_validation_error
    rescue_from NotAuthorizedError, with: :handle_not_authorized
    rescue_from InsufficientRoleError, with: :handle_insufficient_role
    rescue_from NotOwnerError, with: :handle_not_owner

    # Catch-all (production only)
    rescue_from StandardError, with: :handle_standard_error unless Rails.env.development?
  end

  private

  def handle_standard_error(exception)
    Rails.logger.error("Unhandled: #{exception.class} - #{exception.message}")
    Rails.logger.error(exception.backtrace.join("\n"))

    render json: {
      status: "error",
      message: "An unexpected error occurred. Please try again later.",
      error_id: request.request_id
    }, status: :internal_server_error
  end
end
```

This gives you:
- **Professional error handling** in production
- **Fast debugging** in development
- **Consistent API responses**
- **Complete error logging**
- **User-friendly messages**

---

**Related Documentation:**
- [EXCEPTION_HANDLING_REFACTOR.md](EXCEPTION_HANDLING_REFACTOR.md) - Exception-based error handling pattern
- [RBAC_GUIDE.md](RBAC_GUIDE.md) - Role-based access control errors
- [API_DOCUMENTATION.md](API_DOCUMENTATION.md) - API error responses
