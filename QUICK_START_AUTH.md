# Quick Start - JWT Authentication

This is a quick reference guide for testing the newly implemented JWT authentication in your Rails API.

---

## Prerequisites

Make sure your Docker containers are running:

```bash
docker-compose up
```

---

## Step 1: Create a User Account

```bash
curl -X POST http://localhost:3000/api/v1/auth/signup \
  -H "Content-Type: application/json" \
  -d '{
    "user": {
      "name": "Test User",
      "email": "test@example.com",
      "password": "password123",
      "password_confirmation": "password123"
    }
  }'
```

**Expected Response:**
```json
{
  "status": "success",
  "message": "User created successfully",
  "data": {
    "user": {
      "id": 1,
      "name": "Test User",
      "email": "test@example.com",
      ...
    },
    "token": "eyJhbGciOiJIUzI1NiJ9..."
  }
}
```

**Save the token from the response!**

---

## Step 2: Login with Existing Account

```bash
curl -X POST http://localhost:3000/api/v1/auth/login \
  -H "Content-Type: application/json" \
  -d '{
    "email": "test@example.com",
    "password": "password123"
  }'
```

---

## Step 3: Get Current User Info (Authenticated)

Replace `YOUR_TOKEN_HERE` with the actual token from signup/login:

```bash
curl http://localhost:3000/api/v1/auth/me \
  -H "Authorization: Bearer YOUR_TOKEN_HERE"
```

---

## Testing in Rails Console

```bash
# Start Rails console
docker-compose run --rm web rails console
```

```ruby
# Create a user
user = User.create(
  name: "Console User",
  email: "console@example.com",
  password: "password123",
  password_confirmation: "password123"
)

# Verify user was created
user.persisted?  # => true
user.id          # => 1
user.email       # => "console@example.com"

# Test password authentication
user.authenticate("password123")  # => returns user object (success)
user.authenticate("wrong")        # => false (failure)

# Generate a JWT token
token = JsonWebToken.encode(user_id: user.id)
puts token

# Decode the token
decoded = JsonWebToken.decode(token)
puts decoded  # => { "user_id" => 1, "exp" => ... }

# Find user from decoded token
User.find(decoded[:user_id])
```

---

## Common Issues

### 1. Missing Authorization Token

**Error:** `{"status":"error","message":"Missing authorization token"}`

**Fix:** Make sure to include the `Authorization` header with `Bearer` prefix:
```bash
-H "Authorization: Bearer YOUR_TOKEN"
```

---

### 2. Invalid or Expired Token

**Error:** `{"status":"error","message":"Invalid or expired token"}`

**Fix:** Login again to get a new token. Tokens expire after 24 hours.

---

### 3. Email Already Taken

**Error:** `{"status":"error","errors":["Email has already been taken"]}`

**Fix:** Use a different email or login with the existing account instead.

---

## Environment Variables

Make sure your `.env` file has the JWT secret key:

```bash
JWT_SECRET_KEY=your_super_secret_jwt_key_change_this_in_production
```

To generate a new secure key:

```bash
# Using Rails
docker-compose run --rm web rails secret

# Using OpenSSL
openssl rand -hex 64
```

---

## Next Steps

1. Read the complete guide: [JWT_AUTHENTICATION_GUIDE.md](JWT_AUTHENTICATION_GUIDE.md)
2. Check API documentation: [API_DOCUMENTATION.md](API_DOCUMENTATION.md)
3. Try protecting your Posts and Comments endpoints
4. Implement refresh tokens
5. Add email verification

---

## Protecting Endpoints (Example)

To require authentication for creating posts:

```ruby
# app/controllers/api/v1/posts_controller.rb
class Api::V1::PostsController < ApplicationController
  include Authenticable

  # Require authentication for create, update, destroy
  before_action :authenticate_request!, only: [:create, :update, :destroy]

  def create
    # current_user is now available
    @post = Post.new(post_params)
    # You could also associate post with user:
    # @post = current_user.posts.build(post_params)

    if @post.save
      render json: { status: "success", data: @post }, status: :created
    else
      render json: { status: "error", errors: @post.errors.full_messages },
             status: :unprocessable_entity
    end
  end
end
```

---

Happy coding! 🚀
