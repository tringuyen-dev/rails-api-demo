# JWT Authentication Guide for Rails API

This guide explains JWT (JSON Web Token) authentication implementation in Rails, perfect for developers coming from Laravel or learning Rails for the first time.

---

## Table of Contents

- [What is JWT?](#what-is-jwt)
- [How JWT Works](#how-jwt-works)
- [Architecture Overview](#architecture-overview)
- [Implementation Details](#implementation-details)
- [API Endpoints](#api-endpoints)
- [Testing Authentication](#testing-authentication)
- [Security Best Practices](#security-best-practices)
- [Comparison with Laravel](#comparison-with-laravel)

---

## What is JWT?

**JWT (JSON Web Token)** is a compact, URL-safe token format used for securely transmitting information between parties. In API authentication, JWT tokens are used instead of traditional sessions.

### JWT Structure

A JWT consists of three parts separated by dots (`.`):

```
header.payload.signature
```

Example:
```
eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJ1c2VyX2lkIjoxLCJleHAiOjE2OTk5OTk5OTl9.signature_hash
```

**Parts:**
1. **Header**: Algorithm and token type
2. **Payload**: Data (claims) like user_id, expiration time
3. **Signature**: Ensures token hasn't been tampered with

---

## How JWT Works

### Authentication Flow

```
┌─────────┐                                    ┌─────────┐
│ Client  │                                    │  Server │
└────┬────┘                                    └────┬────┘
     │                                              │
     │  1. POST /auth/signup or /auth/login        │
     │  { email, password }                        │
     ├────────────────────────────────────────────>│
     │                                              │
     │                                              │ 2. Validate credentials
     │                                              │ 3. Generate JWT token
     │                                              │
     │  4. Return { user, token }                  │
     │<────────────────────────────────────────────┤
     │                                              │
     │  5. Store token in client                   │
     │                                              │
     │  6. Make authenticated request              │
     │  Authorization: Bearer <token>              │
     ├────────────────────────────────────────────>│
     │                                              │
     │                                              │ 7. Verify token
     │                                              │ 8. Decode user_id
     │                                              │
     │  9. Return protected resource               │
     │<────────────────────────────────────────────┤
     │                                              │
```

### Key Concepts

- **Stateless**: No server-side session storage needed
- **Self-contained**: Token contains all user information
- **Scalable**: Easy to use across multiple servers
- **Secure**: Digitally signed to prevent tampering

---

## Architecture Overview

### File Structure

```
app/
├── models/
│   └── user.rb                    # User model with has_secure_password
├── controllers/
│   ├── concerns/
│   │   └── authenticable.rb       # Authentication logic (like middleware)
│   └── api/v1/
│       └── authentication_controller.rb  # Signup, login, me endpoints
└── services/
    └── json_web_token.rb          # JWT encode/decode service

config/
└── routes.rb                      # Authentication routes

db/
└── migrate/
    └── xxx_create_users.rb        # Users table migration

.env                               # JWT_SECRET_KEY configuration
```

---

## Implementation Details

### 1. User Model (`app/models/user.rb`)

The User model uses Rails' built-in `has_secure_password` for password encryption.

```ruby
class User < ApplicationRecord
  # has_secure_password provides:
  # - password and password_confirmation virtual attributes
  # - authenticate method to verify password
  # - password validations
  # - stores encrypted password in password_digest column using bcrypt
  has_secure_password

  # Validations
  validates :email, presence: true, uniqueness: true,
            format: { with: URI::MailTo::EMAIL_REGEXP }
  validates :name, presence: true
  validates :password, length: { minimum: 6 },
            if: -> { new_record? || !password.nil? }

  # Normalize email before saving
  before_save :downcase_email

  private

  def downcase_email
    self.email = email.downcase
  end
end
```

**Key Points:**
- `has_secure_password` requires `bcrypt` gem
- Password is never stored in plain text
- `password_digest` column stores the encrypted password
- `authenticate(password)` method verifies password

**Laravel Equivalent:**
```php
// Laravel uses Hash facade
use Illuminate\Support\Facades\Hash;

// Creating user
Hash::make($password);

// Verifying password
Hash::check($password, $user->password);
```

---

### 2. JWT Service (`app/services/json_web_token.rb`)

This service handles token encoding and decoding.

```ruby
class JsonWebToken
  SECRET_KEY = ENV.fetch("JWT_SECRET_KEY") { Rails.application.secret_key_base }

  # Encode user data into JWT token
  def self.encode(payload, exp = 24.hours.from_now)
    payload[:exp] = exp.to_i
    JWT.encode(payload, SECRET_KEY, "HS256")
  end

  # Decode JWT token
  def self.decode(token)
    body = JWT.decode(token, SECRET_KEY, true, { algorithm: "HS256" })[0]
    HashWithIndifferentAccess.new(body)
  rescue JWT::ExpiredSignature, JWT::DecodeError
    nil
  end
end
```

**Key Points:**
- Uses HS256 (HMAC-SHA256) algorithm
- Default expiration: 24 hours
- Returns `nil` if token is invalid or expired
- Secret key from environment variable

**Configuration (.env):**
```bash
JWT_SECRET_KEY=your_super_secret_jwt_key_change_this_in_production
```

**Generate a secure secret:**
```bash
# Option 1: Rails secret generator (in Docker)
docker-compose run --rm web rails secret

# Option 2: OpenSSL
openssl rand -hex 64
```

---

### 3. Authentication Concern (`app/controllers/concerns/authenticable.rb`)

This module provides authentication functionality to controllers (similar to Laravel middleware).

```ruby
module Authenticable
  extend ActiveSupport::Concern

  included do
    attr_reader :current_user
  end

  # Authenticate request by validating JWT token
  def authenticate_request!
    header = request.headers["Authorization"]

    if header.blank?
      render json: { status: "error", message: "Missing authorization token" },
             status: :unauthorized
      return
    end

    # Extract token from "Bearer <token>" format
    token = header.split(" ").last
    decoded = JsonWebToken.decode(token)

    if decoded.nil?
      render json: { status: "error", message: "Invalid or expired token" },
             status: :unauthorized
      return
    end

    @current_user = User.find_by(id: decoded[:user_id])

    if @current_user.nil?
      render json: { status: "error", message: "User not found" },
             status: :unauthorized
    end
  end
end
```

**Usage in Controllers:**
```ruby
class Api::V1::PostsController < ApplicationController
  include Authenticable
  before_action :authenticate_request!, only: [:create, :update, :destroy]

  def create
    # current_user is available here
    @post = current_user.posts.build(post_params)
    # ...
  end
end
```

---

### 4. Authentication Controller

Handles user registration, login, and user info retrieval.

**Key Methods:**

#### Signup
```ruby
def signup
  user = User.new(signup_params)

  if user.save
    token = JsonWebToken.encode(user_id: user.id)
    render json: { status: "success", data: { user: user, token: token } },
           status: :created
  else
    render json: { status: "error", errors: user.errors.full_messages },
           status: :unprocessable_entity
  end
end
```

#### Login
```ruby
def login
  user = User.find_by(email: params[:email]&.downcase)

  if user&.authenticate(params[:password])
    token = JsonWebToken.encode(user_id: user.id)
    render json: { status: "success", data: { user: user, token: token } }
  else
    render json: { status: "error", message: "Invalid email or password" },
           status: :unauthorized
  end
end
```

#### Current User Info
```ruby
def me
  # Requires authentication (before_action :authenticate_request!)
  render json: { status: "success", data: { user: current_user } }
end
```

---

## API Endpoints

### 1. User Signup

**Endpoint:** `POST /api/v1/auth/signup`

**Request:**
```bash
curl -X POST http://localhost:3000/api/v1/auth/signup \
  -H "Content-Type: application/json" \
  -d '{
    "user": {
      "name": "John Doe",
      "email": "john@example.com",
      "password": "password123",
      "password_confirmation": "password123"
    }
  }'
```

**Response (201 Created):**
```json
{
  "status": "success",
  "message": "User created successfully",
  "data": {
    "user": {
      "id": 1,
      "name": "John Doe",
      "email": "john@example.com",
      "created_at": "2025-10-13T06:30:00.000Z",
      "updated_at": "2025-10-13T06:30:00.000Z"
    },
    "token": "eyJhbGciOiJIUzI1NiJ9.eyJ1c2VyX2lkIjoxLCJleHAiOjE2OTk5OTk5OTl9.signature"
  }
}
```

**Validation Errors (422):**
```json
{
  "status": "error",
  "errors": [
    "Email can't be blank",
    "Email is invalid",
    "Password is too short (minimum is 6 characters)",
    "Password confirmation doesn't match Password"
  ]
}
```

---

### 2. User Login

**Endpoint:** `POST /api/v1/auth/login`

**Request:**
```bash
curl -X POST http://localhost:3000/api/v1/auth/login \
  -H "Content-Type: application/json" \
  -d '{
    "email": "john@example.com",
    "password": "password123"
  }'
```

**Response (200 OK):**
```json
{
  "status": "success",
  "message": "Login successful",
  "data": {
    "user": {
      "id": 1,
      "name": "John Doe",
      "email": "john@example.com",
      "created_at": "2025-10-13T06:30:00.000Z",
      "updated_at": "2025-10-13T06:30:00.000Z"
    },
    "token": "eyJhbGciOiJIUzI1NiJ9.eyJ1c2VyX2lkIjoxLCJleHAiOjE2OTk5OTk5OTl9.signature"
  }
}
```

**Invalid Credentials (401):**
```json
{
  "status": "error",
  "message": "Invalid email or password"
}
```

---

### 3. Get Current User

**Endpoint:** `GET /api/v1/auth/me`

**Request:**
```bash
curl http://localhost:3000/api/v1/auth/me \
  -H "Authorization: Bearer eyJhbGciOiJIUzI1NiJ9.eyJ1c2VyX2lkIjoxLCJleHAiOjE2OTk5OTk5OTl9.signature"
```

**Response (200 OK):**
```json
{
  "status": "success",
  "data": {
    "user": {
      "id": 1,
      "name": "John Doe",
      "email": "john@example.com",
      "created_at": "2025-10-13T06:30:00.000Z",
      "updated_at": "2025-10-13T06:30:00.000Z"
    }
  }
}
```

**Missing Token (401):**
```json
{
  "status": "error",
  "message": "Missing authorization token"
}
```

**Invalid Token (401):**
```json
{
  "status": "error",
  "message": "Invalid or expired token"
}
```

---

## Testing Authentication

### Using Rails Console

```bash
# Start Rails console in Docker
docker-compose run --rm web rails console
```

```ruby
# Create a user
user = User.create(
  name: "Test User",
  email: "test@example.com",
  password: "password123",
  password_confirmation: "password123"
)

# Check if user was created
user.persisted?  # => true
user.errors.full_messages  # => [] (empty if no errors)

# Authenticate user (verify password)
user.authenticate("password123")  # => returns user object
user.authenticate("wrong")        # => false

# Generate JWT token
token = JsonWebToken.encode(user_id: user.id)
# => "eyJhbGciOiJIUzI1NiJ9..."

# Decode token
decoded = JsonWebToken.decode(token)
# => { "user_id" => 1, "exp" => 1699999999 }

# Find user from token
User.find(decoded[:user_id])
```

---

### Using cURL

#### 1. Sign up a new user
```bash
curl -X POST http://localhost:3000/api/v1/auth/signup \
  -H "Content-Type: application/json" \
  -d '{
    "user": {
      "name": "Jane Smith",
      "email": "jane@example.com",
      "password": "secure123",
      "password_confirmation": "secure123"
    }
  }'
```

#### 2. Login (save the token from response)
```bash
curl -X POST http://localhost:3000/api/v1/auth/login \
  -H "Content-Type: application/json" \
  -d '{
    "email": "jane@example.com",
    "password": "secure123"
  }'
```

#### 3. Access protected endpoint
```bash
# Replace <your_token> with actual token from login response
curl http://localhost:3000/api/v1/auth/me \
  -H "Authorization: Bearer <your_token>"
```

#### 4. Create a post (example of protected endpoint)
```bash
curl -X POST http://localhost:3000/api/v1/posts \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer <your_token>" \
  -d '{
    "post": {
      "title": "My Authenticated Post",
      "body": "This post requires authentication",
      "author": "Jane Smith",
      "published": true
    }
  }'
```

---

## Security Best Practices

### 1. Environment Variables

**Always use environment variables for sensitive data:**

```bash
# .env file (never commit to git!)
JWT_SECRET_KEY=your_super_secret_key_here
```

**Add to .gitignore:**
```
.env
.env.local
.env.*.local
```

---

### 2. Strong Secret Keys

Generate secure random keys:

```bash
# Using Rails
docker-compose run --rm web rails secret

# Using OpenSSL
openssl rand -hex 64

# Using Ruby
docker-compose run --rm web ruby -e "require 'securerandom'; puts SecureRandom.hex(64)"
```

---

### 3. Token Expiration

Set appropriate expiration times:

```ruby
# Short-lived tokens (1 hour)
token = JsonWebToken.encode({ user_id: user.id }, 1.hour.from_now)

# Default (24 hours)
token = JsonWebToken.encode(user_id: user.id)

# Long-lived tokens (7 days) - not recommended
token = JsonWebToken.encode({ user_id: user.id }, 7.days.from_now)
```

**Best Practice:** Use short-lived access tokens + refresh tokens for better security.

---

### 4. HTTPS Only

**In production, always use HTTPS:**

```ruby
# config/environments/production.rb
config.force_ssl = true
```

---

### 5. Password Requirements

Add stronger password validations:

```ruby
# app/models/user.rb
validates :password,
  length: { minimum: 8 },
  format: {
    with: /\A(?=.*[a-z])(?=.*[A-Z])(?=.*\d)/,
    message: "must include at least one lowercase letter, one uppercase letter, and one digit"
  },
  if: -> { new_record? || !password.nil? }
```

---

### 6. Rate Limiting

Consider adding rate limiting to prevent brute force attacks:

```ruby
# Gemfile
gem 'rack-attack'

# config/initializers/rack_attack.rb
Rack::Attack.throttle('login', limit: 5, period: 60) do |req|
  if req.path == '/api/v1/auth/login' && req.post?
    req.ip
  end
end
```

---

## Comparison with Laravel

### Authentication Setup

**Laravel (with tymon/jwt-auth):**
```php
// Install
composer require tymon/jwt-auth

// Publish config
php artisan vendor:publish --provider="Tymon\JWTAuth\Providers\LaravelServiceProvider"

// Generate secret
php artisan jwt:secret

// User model
use Tymon\JWTAuth\Contracts\JWTSubject;

class User extends Authenticatable implements JWTSubject {
    public function getJWTIdentifier() {
        return $this->getKey();
    }

    public function getJWTCustomClaims() {
        return [];
    }
}

// Controller
$token = JWTAuth::fromUser($user);
$user = JWTAuth::parseToken()->authenticate();
```

**Rails (this implementation):**
```ruby
# Install
# Add to Gemfile: gem 'jwt', '~> 2.8'
bundle install

# Generate secret
rails secret  # Add to .env as JWT_SECRET_KEY

# User model
class User < ApplicationRecord
  has_secure_password
end

# Service
token = JsonWebToken.encode(user_id: user.id)
decoded = JsonWebToken.decode(token)
user = User.find(decoded[:user_id])
```

---

### Protecting Routes

**Laravel:**
```php
// routes/api.php
Route::middleware('auth:api')->group(function () {
    Route::apiResource('posts', PostController::class);
});

// Or in controller
public function __construct() {
    $this->middleware('auth:api')->except(['index', 'show']);
}
```

**Rails:**
```ruby
# app/controllers/api/v1/posts_controller.rb
class Api::V1::PostsController < ApplicationController
  include Authenticable
  before_action :authenticate_request!, except: [:index, :show]
end
```

---

### Key Differences

| Feature | Laravel | Rails |
|---------|---------|-------|
| **Package** | tymon/jwt-auth | jwt gem |
| **Password** | Hash facade | has_secure_password |
| **Middleware** | Middleware classes | Concerns (modules) |
| **Config** | config/jwt.php | .env + service class |
| **Token Access** | JWTAuth facade | Custom service |
| **User Model** | Implements JWTSubject | No interface needed |

---

## Common Issues and Solutions

### Issue 1: "Missing authorization token"

**Problem:** Forgot to include Authorization header

**Solution:**
```bash
# Make sure to include the header
curl http://localhost:3000/api/v1/auth/me \
  -H "Authorization: Bearer <your_token>"
```

---

### Issue 2: "Invalid or expired token"

**Problem:** Token has expired or is malformed

**Solution:** Login again to get a new token

---

### Issue 3: "Email has already been taken"

**Problem:** User already exists with that email

**Solution:** Use a different email or login instead

---

### Issue 4: BCrypt errors

**Problem:** bcrypt gem not installed properly

**Solution:**
```bash
# Rebuild the Docker image
docker-compose build

# Or reinstall gems
docker-compose run --rm web bundle install
```

---

## Next Steps

### 1. Add Refresh Tokens
Implement refresh tokens for better security:
- Short-lived access tokens (15 minutes)
- Long-lived refresh tokens (7 days)
- Refresh endpoint to get new access token

### 2. Email Verification
Add email verification on signup:
- Generate verification token
- Send verification email
- Verify endpoint

### 3. Password Reset
Implement forgot password functionality:
- Request reset endpoint
- Send reset email with token
- Reset password endpoint

### 4. OAuth Integration
Add social login (Google, Facebook, GitHub):
- Use `omniauth` gem
- Configure OAuth providers
- Handle OAuth callbacks

### 5. Role-Based Access Control (RBAC)
Add user roles and permissions:
- Admin, User, Guest roles
- Authorization policies
- Role checking in controllers

---

## Resources

### Official Documentation
- **Rails Guides**: https://guides.rubyonrails.org/
- **JWT.io**: https://jwt.io/
- **bcrypt**: https://github.com/bcrypt-ruby/bcrypt-ruby
- **ruby-jwt**: https://github.com/jwt/ruby-jwt

### Tutorials
- **Rails API Authentication**: https://www.digitalocean.com/community/tutorials/build-a-restful-json-api-with-rails-5-part-two
- **JWT Best Practices**: https://curity.io/resources/learn/jwt-best-practices/

---

**Happy coding! 🚀**
