# Rails API Documentation

Complete API reference for the Rails API Demo project.

**Base URL:** `http://localhost:3000`

---

## Table of Contents

- [Authentication](#authentication)
- [Response Format](#response-format)
- [Error Handling](#error-handling)
- [Authentication API](#authentication-api)
  - [User Signup](#1-user-signup)
  - [User Login](#2-user-login)
  - [Get Current User](#3-get-current-user)
- [Posts API](#posts-api)
- [Comments API](#comments-api)
- [Testing with Postman](#testing-with-postman)
- [Testing with cURL](#testing-with-curl)

---

## Authentication

**Status:** JWT (JSON Web Token) authentication implemented

### Authentication Endpoints

| Method | Endpoint | Description | Auth Required |
|--------|----------|-------------|---------------|
| POST | `/api/v1/auth/signup` | Register new user | No |
| POST | `/api/v1/auth/login` | Login user | No |
| GET | `/api/v1/auth/me` | Get current user | Yes |

### Using JWT Tokens

All authenticated requests must include the JWT token in the `Authorization` header:

```
Authorization: Bearer <your_jwt_token>
```

**Example:**
```bash
curl http://localhost:3000/api/v1/auth/me \
  -H "Authorization: Bearer eyJhbGciOiJIUzI1NiJ9.eyJ1c2VyX2lkIjoxfQ.signature"
```

### Token Information

- **Expiration:** 24 hours
- **Algorithm:** HS256 (HMAC-SHA256)
- **Format:** `Bearer <token>`

For detailed authentication guide, see [JWT_AUTHENTICATION_GUIDE.md](JWT_AUTHENTICATION_GUIDE.md)

---

## Response Format

### Success Response

```json
{
  "status": "success",
  "data": { ... },
  "message": "Optional success message"
}
```

### Error Response

```json
{
  "status": "error",
  "errors": ["Error message 1", "Error message 2"],
  "message": "Optional error message"
}
```

### HTTP Status Codes

| Code | Meaning |
|------|---------|
| 200 | OK - Request successful |
| 201 | Created - Resource created successfully |
| 401 | Unauthorized - Invalid or missing authentication |
| 404 | Not Found - Resource not found |
| 422 | Unprocessable Entity - Validation failed |
| 500 | Internal Server Error |

---

## Error Handling

### Validation Errors (422)

```json
{
  "status": "error",
  "errors": [
    "Title can't be blank",
    "Body is too short (minimum is 10 characters)"
  ]
}
```

### Not Found (404)

```json
{
  "status": "error",
  "message": "Post not found"
}
```

---

## Authentication API

### 1. User Signup

**Endpoint:** `POST /api/v1/auth/signup`

**Description:** Register a new user account.

**Authentication:** Not required

**Request Body:**
```json
{
  "user": {
    "name": "John Doe",
    "email": "john@example.com",
    "password": "password123",
    "password_confirmation": "password123"
  }
}
```

**Field Validations:**
- `name` (string, required)
- `email` (string, required, valid email format, unique)
- `password` (string, required, minimum 6 characters)
- `password_confirmation` (string, required, must match password)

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

**Response (422 Unprocessable Entity):**
```json
{
  "status": "error",
  "errors": [
    "Email can't be blank",
    "Email is invalid",
    "Email has already been taken",
    "Password is too short (minimum is 6 characters)"
  ]
}
```

---

### 2. User Login

**Endpoint:** `POST /api/v1/auth/login`

**Description:** Authenticate user and receive JWT token.

**Authentication:** Not required

**Request Body:**
```json
{
  "email": "john@example.com",
  "password": "password123"
}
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

**Response (401 Unauthorized):**
```json
{
  "status": "error",
  "message": "Invalid email or password"
}
```

---

### 3. Get Current User

**Endpoint:** `GET /api/v1/auth/me`

**Description:** Get authenticated user information.

**Authentication:** Required

**Headers:**
```
Authorization: Bearer <your_jwt_token>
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

**Response (401 Unauthorized - Missing Token):**
```json
{
  "status": "error",
  "message": "Missing authorization token"
}
```

**Response (401 Unauthorized - Invalid Token):**
```json
{
  "status": "error",
  "message": "Invalid or expired token"
}
```

---

## Posts API

### 1. Get All Posts

**Endpoint:** `GET /api/v1/posts`

**Description:** Retrieve all posts with their comments, ordered by creation date (newest first).

**Request:**
```http
GET /api/v1/posts HTTP/1.1
Host: localhost:3000
Accept: application/json
```

**Response (200 OK):**
```json
{
  "status": "success",
  "data": [
    {
      "id": 1,
      "title": "Getting Started with Rails",
      "body": "Rails is a powerful web framework...",
      "author": "John Doe",
      "published": true,
      "created_at": "2025-10-10T07:49:48.537Z",
      "updated_at": "2025-10-10T07:49:48.537Z",
      "comments": [
        {
          "id": 1,
          "body": "Great introduction!",
          "author": "Alice",
          "post_id": 1,
          "created_at": "2025-10-10T07:49:48.592Z",
          "updated_at": "2025-10-10T07:49:48.592Z"
        }
      ]
    }
  ]
}
```

---

### 2. Get Single Post

**Endpoint:** `GET /api/v1/posts/:id`

**Description:** Retrieve a specific post by ID with all its comments.

**URL Parameters:**
- `id` (integer, required) - Post ID

**Request:**
```http
GET /api/v1/posts/1 HTTP/1.1
Host: localhost:3000
Accept: application/json
```

**Response (200 OK):**
```json
{
  "status": "success",
  "data": {
    "id": 1,
    "title": "Getting Started with Rails",
    "body": "Rails is a powerful web framework...",
    "author": "John Doe",
    "published": true,
    "created_at": "2025-10-10T07:49:48.537Z",
    "updated_at": "2025-10-10T07:49:48.537Z",
    "comments": [...]
  }
}
```

**Response (404 Not Found):**
```json
{
  "status": "error",
  "message": "Post not found"
}
```

---

### 3. Create Post

**Endpoint:** `POST /api/v1/posts`

**Description:** Create a new post.

**Request Body:**
```json
{
  "post": {
    "title": "My New Post",
    "body": "This is the content of my new post.",
    "author": "John Doe",
    "published": true
  }
}
```

**Field Validations:**
- `title` (string, required) - 3-100 characters
- `body` (text, required) - No minimum length
- `author` (string, required)
- `published` (boolean, optional) - Defaults to false

**Request:**
```http
POST /api/v1/posts HTTP/1.1
Host: localhost:3000
Content-Type: application/json
Accept: application/json

{
  "post": {
    "title": "My New Post",
    "body": "This is the content.",
    "author": "John Doe",
    "published": true
  }
}
```

**Response (201 Created):**
```json
{
  "status": "success",
  "message": "Post created successfully",
  "data": {
    "id": 4,
    "title": "My New Post",
    "body": "This is the content.",
    "author": "John Doe",
    "published": true,
    "created_at": "2025-10-10T08:00:00.000Z",
    "updated_at": "2025-10-10T08:00:00.000Z"
  }
}
```

**Response (422 Unprocessable Entity):**
```json
{
  "status": "error",
  "errors": [
    "Title can't be blank",
    "Title is too short (minimum is 3 characters)",
    "Body can't be blank",
    "Author can't be blank"
  ]
}
```

---

### 4. Update Post

**Endpoint:** `PATCH /api/v1/posts/:id` or `PUT /api/v1/posts/:id`

**Description:** Update an existing post. You can update any field(s).

**URL Parameters:**
- `id` (integer, required) - Post ID

**Request Body:**
```json
{
  "post": {
    "title": "Updated Title",
    "published": true
  }
}
```

**Request:**
```http
PATCH /api/v1/posts/1 HTTP/1.1
Host: localhost:3000
Content-Type: application/json
Accept: application/json

{
  "post": {
    "title": "Updated Title"
  }
}
```

**Response (200 OK):**
```json
{
  "status": "success",
  "message": "Post updated successfully",
  "data": {
    "id": 1,
    "title": "Updated Title",
    "body": "Original body...",
    "author": "John Doe",
    "published": true,
    "created_at": "2025-10-10T07:49:48.537Z",
    "updated_at": "2025-10-10T08:05:00.000Z"
  }
}
```

**Response (404 Not Found):**
```json
{
  "status": "error",
  "message": "Post not found"
}
```

**Response (422 Unprocessable Entity):**
```json
{
  "status": "error",
  "errors": [
    "Title is too short (minimum is 3 characters)"
  ]
}
```

---

### 5. Delete Post

**Endpoint:** `DELETE /api/v1/posts/:id`

**Description:** Delete a post. This will also delete all associated comments (cascade delete).

**URL Parameters:**
- `id` (integer, required) - Post ID

**Request:**
```http
DELETE /api/v1/posts/1 HTTP/1.1
Host: localhost:3000
Accept: application/json
```

**Response (200 OK):**
```json
{
  "status": "success",
  "message": "Post deleted successfully"
}
```

**Response (404 Not Found):**
```json
{
  "status": "error",
  "message": "Post not found"
}
```

---

## Comments API

### 1. Get Post Comments

**Endpoint:** `GET /api/v1/posts/:post_id/comments`

**Description:** Retrieve all comments for a specific post, ordered by creation date (newest first).

**URL Parameters:**
- `post_id` (integer, required) - Post ID

**Request:**
```http
GET /api/v1/posts/1/comments HTTP/1.1
Host: localhost:3000
Accept: application/json
```

**Response (200 OK):**
```json
{
  "status": "success",
  "data": [
    {
      "id": 2,
      "body": "Very helpful for beginners",
      "author": "Charlie",
      "post_id": 1,
      "created_at": "2025-10-10T07:49:48.598Z",
      "updated_at": "2025-10-10T07:49:48.598Z"
    },
    {
      "id": 1,
      "body": "Great introduction!",
      "author": "Alice",
      "post_id": 1,
      "created_at": "2025-10-10T07:49:48.592Z",
      "updated_at": "2025-10-10T07:49:48.592Z"
    }
  ]
}
```

**Response (404 Not Found):**
```json
{
  "status": "error",
  "message": "Post not found"
}
```

---

### 2. Create Comment

**Endpoint:** `POST /api/v1/posts/:post_id/comments`

**Description:** Create a new comment on a post.

**URL Parameters:**
- `post_id` (integer, required) - Post ID

**Request Body:**
```json
{
  "comment": {
    "body": "Great post! Very informative.",
    "author": "Jane Smith"
  }
}
```

**Field Validations:**
- `body` (text, required)
- `author` (string, required)

**Request:**
```http
POST /api/v1/posts/1/comments HTTP/1.1
Host: localhost:3000
Content-Type: application/json
Accept: application/json

{
  "comment": {
    "body": "Great post!",
    "author": "Jane Smith"
  }
}
```

**Response (201 Created):**
```json
{
  "status": "success",
  "message": "Comment created successfully",
  "data": {
    "id": 4,
    "body": "Great post!",
    "author": "Jane Smith",
    "post_id": 1,
    "created_at": "2025-10-10T08:10:00.000Z",
    "updated_at": "2025-10-10T08:10:00.000Z"
  }
}
```

**Response (422 Unprocessable Entity):**
```json
{
  "status": "error",
  "errors": [
    "Body can't be blank",
    "Author can't be blank"
  ]
}
```

---

### 3. Update Comment

**Endpoint:** `PATCH /api/v1/posts/:post_id/comments/:id` or `PUT /api/v1/posts/:post_id/comments/:id`

**Description:** Update an existing comment.

**URL Parameters:**
- `post_id` (integer, required) - Post ID
- `id` (integer, required) - Comment ID

**Request Body:**
```json
{
  "comment": {
    "body": "Updated comment text"
  }
}
```

**Request:**
```http
PATCH /api/v1/posts/1/comments/1 HTTP/1.1
Host: localhost:3000
Content-Type: application/json
Accept: application/json

{
  "comment": {
    "body": "Updated comment"
  }
}
```

**Response (200 OK):**
```json
{
  "status": "success",
  "message": "Comment updated successfully",
  "data": {
    "id": 1,
    "body": "Updated comment",
    "author": "Alice",
    "post_id": 1,
    "created_at": "2025-10-10T07:49:48.592Z",
    "updated_at": "2025-10-10T08:15:00.000Z"
  }
}
```

---

### 4. Delete Comment

**Endpoint:** `DELETE /api/v1/posts/:post_id/comments/:id`

**Description:** Delete a comment from a post.

**URL Parameters:**
- `post_id` (integer, required) - Post ID
- `id` (integer, required) - Comment ID

**Request:**
```http
DELETE /api/v1/posts/1/comments/1 HTTP/1.1
Host: localhost:3000
Accept: application/json
```

**Response (200 OK):**
```json
{
  "status": "success",
  "message": "Comment deleted successfully"
}
```

**Response (404 Not Found):**
```json
{
  "status": "error",
  "message": "Comment not found"
}
```

---

## Testing with Postman

### Import Collection

1. Open Postman
2. Click **Import** button
3. Select **[POSTMAN_COLLECTION.json](POSTMAN_COLLECTION.json)**
4. The collection "Rails API Demo" will be imported

### Configure Environment

1. Create a new environment in Postman
2. Add variable:
   - **Variable:** `base_url`
   - **Value:** `http://localhost:3000`
3. Save and select the environment

### Test Endpoints

All endpoints are pre-configured with:
- ✅ Correct HTTP methods
- ✅ Headers (Content-Type, Accept)
- ✅ Sample request bodies
- ✅ Descriptions and validation rules

---

## Testing with cURL

### Authentication

#### Signup
```bash
curl -X POST http://localhost:3000/api/v1/auth/signup \
  -H 'Content-Type: application/json' \
  -d '{
    "user": {
      "name": "Jane Smith",
      "email": "jane@example.com",
      "password": "password123",
      "password_confirmation": "password123"
    }
  }'
```

#### Login
```bash
curl -X POST http://localhost:3000/api/v1/auth/login \
  -H 'Content-Type: application/json' \
  -d '{
    "email": "jane@example.com",
    "password": "password123"
  }'
```

#### Get Current User (requires token)
```bash
curl http://localhost:3000/api/v1/auth/me \
  -H 'Authorization: Bearer YOUR_TOKEN_HERE'
```

### Posts

#### Get All Posts
```bash
curl http://localhost:3000/api/v1/posts
```

#### Get Single Post
```bash
curl http://localhost:3000/api/v1/posts/1
```

#### Create Post
```bash
curl -X POST http://localhost:3000/api/v1/posts \
  -H 'Content-Type: application/json' \
  -d '{
    "post": {
      "title": "My New Post",
      "body": "Post content here",
      "author": "John Doe",
      "published": true
    }
  }'
```

#### Update Post
```bash
curl -X PATCH http://localhost:3000/api/v1/posts/1 \
  -H 'Content-Type: application/json' \
  -d '{
    "post": {
      "title": "Updated Title"
    }
  }'
```

#### Delete Post
```bash
curl -X DELETE http://localhost:3000/api/v1/posts/1
```

### Comments

#### Get Post Comments
```bash
curl http://localhost:3000/api/v1/posts/1/comments
```

#### Create Comment
```bash
curl -X POST http://localhost:3000/api/v1/posts/1/comments \
  -H 'Content-Type: application/json' \
  -d '{
    "comment": {
      "body": "Great post!",
      "author": "Jane Smith"
    }
  }'
```

#### Update Comment
```bash
curl -X PATCH http://localhost:3000/api/v1/posts/1/comments/1 \
  -H 'Content-Type: application/json' \
  -d '{
    "comment": {
      "body": "Updated comment"
    }
  }'
```

#### Delete Comment
```bash
curl -X DELETE http://localhost:3000/api/v1/posts/1/comments/1
```

---

## Quick Reference

### Available Endpoints

| Method | Endpoint | Description | Auth Required |
|--------|----------|-------------|---------------|
| **Authentication** |
| POST | `/api/v1/auth/signup` | Register new user | No |
| POST | `/api/v1/auth/login` | Login user | No |
| GET | `/api/v1/auth/me` | Get current user | Yes |
| **Posts** |
| GET | `/api/v1/posts` | Get all posts | No |
| GET | `/api/v1/posts/:id` | Get single post | No |
| POST | `/api/v1/posts` | Create post | No |
| PATCH/PUT | `/api/v1/posts/:id` | Update post | No |
| DELETE | `/api/v1/posts/:id` | Delete post | No |
| **Comments** |
| GET | `/api/v1/posts/:post_id/comments` | Get post comments | No |
| POST | `/api/v1/posts/:post_id/comments` | Create comment | No |
| PATCH/PUT | `/api/v1/posts/:post_id/comments/:id` | Update comment | No |
| DELETE | `/api/v1/posts/:post_id/comments/:id` | Delete comment | No |
| **Health** |
| GET | `/up` | Health check | No |

### Data Models

#### Post
```json
{
  "id": 1,
  "title": "string (3-100 chars)",
  "body": "text",
  "author": "string",
  "published": "boolean",
  "created_at": "datetime",
  "updated_at": "datetime",
  "comments": []
}
```

#### Comment
```json
{
  "id": 1,
  "body": "text",
  "author": "string",
  "post_id": 1,
  "created_at": "datetime",
  "updated_at": "datetime"
}
```

#### User
```json
{
  "id": 1,
  "name": "string",
  "email": "string (email format)",
  "created_at": "datetime",
  "updated_at": "datetime"
}
```

---

## Additional Resources

- **JWT Authentication Guide:** [JWT_AUTHENTICATION_GUIDE.md](JWT_AUTHENTICATION_GUIDE.md) - Complete authentication tutorial
- **API Guide:** [API_GUIDE.md](API_GUIDE.md) - Rails vs Laravel comparison
- **Docker Setup:** [DOCKER_SETUP.md](DOCKER_SETUP.md) - Running with Docker
- **Validation Patterns:** [VALIDATION_PATTERNS.md](VALIDATION_PATTERNS.md) - Form Objects guide

---

## Support

For issues or questions:
1. Check the logs: `docker-compose logs -f web`
2. Run Rails console: `docker-compose run --rm web rails console`
3. Check routes: `docker-compose run --rm web rails routes`

---

**Happy testing! 🚀**
