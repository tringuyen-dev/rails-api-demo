# Role-Based Access Control (RBAC) Guide

A comprehensive guide to implementing and using Role-Based Access Control in your Rails API application.

---

## Table of Contents

- [What is RBAC?](#what-is-rbac)
- [Role Hierarchy](#role-hierarchy)
- [Implementation Overview](#implementation-overview)
- [User Model with Roles](#user-model-with-roles)
- [Authorization Methods](#authorization-methods)
- [Using RBAC in Controllers](#using-rbac-in-controllers)
- [API Examples](#api-examples)
- [Testing RBAC](#testing-rbac)
- [Comparison with Laravel](#comparison-with-laravel)

---

## What is RBAC?

**Role-Based Access Control (RBAC)** is a security paradigm that restricts system access based on user roles. Instead of checking permissions for each user individually, you assign users to roles, and roles have specific permissions.

### Benefits of RBAC

- **Simplified Management**: Assign permissions to roles, not individual users
- **Scalability**: Easy to manage permissions for large user bases
- **Security**: Clear separation of privileges
- **Flexibility**: Easy to add new roles and permissions

---

## Role Hierarchy

This application implements a hierarchical role system with 4 levels:

```
┌──────────────────────────────────────────────────────┐
│ Role      │ Level │ Description                      │
├──────────────────────────────────────────────────────┤
│ guest     │   0   │ Unauthenticated or limited access│
│ user      │   1   │ Standard authenticated user      │
│ moderator │   2   │ Can moderate content             │
│ admin     │   3   │ Full system access               │
└──────────────────────────────────────────────────────┘
```

### Role Permissions

**Guest** (role: 0)
- View public content
- Limited read-only access

**User** (role: 1)
- All guest permissions
- Create posts and comments
- Edit/delete own content
- View own profile

**Moderator** (role: 2)
- All user permissions
- Edit/delete any post or comment
- Moderate user-generated content
- View user list

**Admin** (role: 3)
- All moderator permissions
- Manage users (CRUD operations)
- Change user roles
- Full system access

---

## Implementation Overview

### Database Schema

```ruby
# Migration: db/migrate/xxx_add_role_to_users.rb
add_column :users, :role, :integer, default: 0, null: false
add_index :users, :role
```

The role is stored as an integer in the database:
- `0` = guest
- `1` = user
- `2` = moderator
- `3` = admin

### File Structure

```
app/
├── models/
│   └── user.rb                           # User model with role enum
├── controllers/
│   ├── concerns/
│   │   ├── authenticable.rb              # JWT authentication
│   │   └── authorizable.rb               # RBAC authorization
│   └── api/v1/
│       ├── authentication_controller.rb  # Login/signup
│       ├── posts_controller.rb           # Example with RBAC
│       └── admin/
│           └── users_controller.rb       # Admin-only controller
```

---

## User Model with Roles

### Role Enum

Rails enums provide a convenient way to work with role values:

```ruby
class User < ApplicationRecord
  # Define roles with integer mapping
  enum :role, { guest: 0, user: 1, moderator: 2, admin: 3 }, default: :user
end
```

### Enum-Generated Methods

Rails automatically creates these methods:

```ruby
user = User.first

# Check specific role
user.admin?           # => true/false
user.moderator?       # => true/false
user.user?            # => true/false
user.guest?           # => true/false

# Get role as string
user.role             # => "admin"

# Get role as integer
User.roles[user.role] # => 3

# Set role
user.admin!           # Sets role to admin
user.moderator!       # Sets role to moderator
user.role = :user     # Sets role to user

# Query by role
User.admin            # All admins
User.where(role: :moderator)  # All moderators
```

### Custom Role Methods

Additional helper methods for role checking:

```ruby
# Check if user has at least the specified role level
user.has_role?(:moderator)  # => true for moderator and admin

# Check if user has any of the specified roles
user.has_any_role?(:admin, :moderator)  # => true if either

# Check if moderator or above
user.moderator_or_above?    # => true for moderator and admin
```

**Implementation:**

```ruby
# app/models/user.rb
def has_role?(role_name)
  User.roles[self.role] >= User.roles[role_name.to_s]
end

def has_any_role?(*role_names)
  role_names.any? { |role_name| self.role == role_name.to_s }
end

def moderator_or_above?
  has_role?(:moderator)
end
```

---

## Authorization Methods

The `Authorizable` concern provides authorization methods for controllers.

### Core Authorization Methods

#### 1. `authorize_role!(required_role)`

Ensures user has at least the specified role level.

```ruby
class Api::V1::Admin::UsersController < ApplicationController
  include Authenticable
  include Authorizable

  before_action :authenticate_request!
  before_action -> { authorize_role!(:admin) }

  def index
    # Only admins can access this
  end
end
```

**Error Response (403 Forbidden):**
```json
{
  "status": "error",
  "message": "Forbidden: You do not have permission to perform this action",
  "required_role": "admin",
  "your_role": "user"
}
```

---

#### 2. `authorize_any_role!(*role_names)`

User must have one of the specified roles.

```ruby
before_action -> { authorize_any_role!(:admin, :moderator) }

def moderate_post
  # Admins and moderators can access
end
```

---

#### 3. `authorize_admin!`

Shortcut for requiring admin role.

```ruby
before_action :authorize_admin!

def delete_user
  # Only admins
end
```

---

#### 4. `authorize_moderator!`

Shortcut for requiring at least moderator role.

```ruby
before_action :authorize_moderator!

def moderate_content
  # Moderators and admins
end
```

---

#### 5. `authorize_owner!(resource, user_key: :user_id)`

Ensures user owns the resource (admins bypass this check).

```ruby
def update
  post = Post.find(params[:id])
  authorize_owner!(post)

  # User can only update their own posts (admins can update any)
  post.update!(post_params)
end
```

**Parameters:**
- `resource`: The ActiveRecord object to check
- `user_key`: The foreign key column name (default: `:user_id`)

---

#### 6. `authorize_owner_or_moderator!(resource, user_key: :user_id)`

Owner, moderators, or admins can access.

```ruby
def destroy
  post = Post.find(params[:id])
  authorize_owner_or_moderator!(post)

  # Owner, moderators, and admins can delete
  post.destroy
end
```

---

### Query Methods (No Errors)

These methods return booleans for conditional logic:

```ruby
# Check if user has role (returns true/false)
if authorized_role?(:admin)
  # Show admin features
end

# Check if user has any role
if authorized_any_role?(:admin, :moderator)
  # Show moderation tools
end

# Check if user owns resource
if owner?(post)
  # Show edit button
end
```

---

## Using RBAC in Controllers

### Pattern 1: Admin-Only Controller

```ruby
class Api::V1::Admin::UsersController < ApplicationController
  include Authenticable
  include Authorizable

  before_action :authenticate_request!
  before_action -> { authorize_admin! }

  def index
    users = User.all
    render json: { data: users }
  end

  def destroy
    user = User.find(params[:id])
    user.destroy
    render json: { message: "User deleted" }
  end
end
```

---

### Pattern 2: Mixed Permissions

```ruby
class Api::V1::PostsController < ApplicationController
  include Authenticable
  include Authorizable

  before_action :set_post, only: [:show, :update, :destroy]
  before_action :authenticate_request!, except: [:index, :show]

  # Anyone can view
  def index
    posts = Post.all
    render json: { data: posts }
  end

  # Authenticated users can create
  def create
    post = current_user.posts.create!(post_params)
    render json: { data: post }, status: :created
  end

  # Owner, moderators, and admins can update/delete
  def update
    authorize_owner_or_moderator!(@post)
    @post.update!(post_params)
    render json: { data: @post }
  end

  def destroy
    authorize_owner_or_moderator!(@post)
    @post.destroy
    render json: { message: "Deleted" }
  end

  private

  def set_post
    @post = Post.find(params[:id])
  end

  def post_params
    params.require(:post).permit(:title, :body)
  end
end
```

---

### Pattern 3: Conditional Logic

```ruby
class Api::V1::PostsController < ApplicationController
  include Authenticable
  include Authorizable

  before_action :authenticate_request!

  def index
    # Admins see all posts, users see only published
    posts = if current_user.admin?
              Post.all
            else
              Post.where(published: true)
            end

    render json: { data: posts }
  end
end
```

---

## API Examples

### 1. User Signup (Default Role)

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

**Response:**
```json
{
  "status": "success",
  "message": "User created successfully",
  "data": {
    "user": {
      "id": 1,
      "name": "John Doe",
      "email": "john@example.com",
      "role": "user",
      "created_at": "2025-10-14T06:30:00.000Z",
      "updated_at": "2025-10-14T06:30:00.000Z"
    },
    "token": "eyJhbGciOiJIUzI1NiJ9..."
  }
}
```

Note: New users get the `user` role by default.

---

### 2. Admin: List All Users

**Request:**
```bash
curl http://localhost:3000/api/v1/admin/users \
  -H "Authorization: Bearer <admin_token>"
```

**Response (Admin):**
```json
{
  "status": "success",
  "data": {
    "users": [
      {
        "id": 1,
        "name": "Admin User",
        "email": "admin@example.com",
        "role": "admin",
        "posts_count": 5,
        "created_at": "2025-10-14T06:00:00.000Z",
        "updated_at": "2025-10-14T06:00:00.000Z"
      },
      {
        "id": 2,
        "name": "Regular User",
        "email": "user@example.com",
        "role": "user",
        "posts_count": 2,
        "created_at": "2025-10-14T07:00:00.000Z",
        "updated_at": "2025-10-14T07:00:00.000Z"
      }
    ],
    "total": 2
  }
}
```

**Error (Non-Admin):**
```json
{
  "status": "error",
  "message": "Forbidden: You do not have permission to perform this action",
  "required_role": "admin",
  "your_role": "user"
}
```

---

### 3. Admin: Update User Role

**Request:**
```bash
curl -X PATCH http://localhost:3000/api/v1/admin/users/2 \
  -H "Authorization: Bearer <admin_token>" \
  -H "Content-Type: application/json" \
  -d '{
    "user": {
      "role": "moderator"
    }
  }'
```

**Response:**
```json
{
  "status": "success",
  "message": "User updated successfully",
  "data": {
    "user": {
      "id": 2,
      "name": "Regular User",
      "email": "user@example.com",
      "role": "moderator",
      "posts_count": 2,
      "created_at": "2025-10-14T07:00:00.000Z",
      "updated_at": "2025-10-14T08:00:00.000Z"
    }
  }
}
```

---

### 4. Moderator: Delete Any Post

**Request:**
```bash
curl -X DELETE http://localhost:3000/api/v1/posts/5 \
  -H "Authorization: Bearer <moderator_token>"
```

**Response:**
```json
{
  "status": "success",
  "message": "Post deleted successfully"
}
```

Note: Regular users can only delete their own posts, but moderators and admins can delete any post.

---

### 5. User: Try to Access Admin Endpoint

**Request:**
```bash
curl http://localhost:3000/api/v1/admin/users \
  -H "Authorization: Bearer <user_token>"
```

**Response (403 Forbidden):**
```json
{
  "status": "error",
  "message": "Forbidden: You do not have permission to perform this action",
  "required_role": "admin",
  "your_role": "user"
}
```

---

## Testing RBAC

### Using Rails Console

```bash
docker-compose run --rm web rails console
```

#### Create Users with Different Roles

```ruby
# Create regular user
user = User.create!(
  name: "Regular User",
  email: "user@example.com",
  password: "password123",
  password_confirmation: "password123"
)
user.role  # => "user"

# Create moderator
moderator = User.create!(
  name: "Moderator",
  email: "mod@example.com",
  password: "password123",
  password_confirmation: "password123"
)
moderator.moderator!  # Set role to moderator
moderator.role  # => "moderator"

# Create admin
admin = User.create!(
  name: "Admin",
  email: "admin@example.com",
  password: "password123",
  password_confirmation: "password123",
  role: :admin  # Can also set during creation
)
admin.role  # => "admin"
```

#### Test Role Checking Methods

```ruby
user = User.find_by(email: "user@example.com")
moderator = User.find_by(email: "mod@example.com")
admin = User.find_by(email: "admin@example.com")

# Test has_role?
user.has_role?(:user)        # => true
user.has_role?(:moderator)   # => false
moderator.has_role?(:user)   # => true (moderator >= user)
admin.has_role?(:moderator)  # => true (admin >= moderator)

# Test specific role checks
user.admin?                  # => false
moderator.moderator?         # => true
admin.admin?                 # => true

# Test moderator_or_above?
user.moderator_or_above?     # => false
moderator.moderator_or_above?  # => true
admin.moderator_or_above?    # => true
```

#### Generate Tokens

```ruby
# Generate tokens for testing
user_token = JsonWebToken.encode(user_id: user.id, role: user.role)
mod_token = JsonWebToken.encode(user_id: moderator.id, role: moderator.role)
admin_token = JsonWebToken.encode(user_id: admin.id, role: admin.role)

# Decode to verify
JsonWebToken.decode(admin_token)
# => {"user_id"=>1, "role"=>"admin", "exp"=>1234567890}
```

#### Test Authorization Logic

```ruby
# Create a post
post = user.posts.create!(
  title: "Test Post",
  body: "Content",
  published: true
)

# Check ownership
post.user_id == user.id      # => true
post.user_id == admin.id     # => false

# Admin can still access (simulating authorize_owner_or_moderator!)
admin.moderator_or_above?    # => true (would allow access)
```

---

### Using cURL

#### 1. Create users with different roles

```bash
# Create regular user
curl -X POST http://localhost:3000/api/v1/auth/signup \
  -H "Content-Type: application/json" \
  -d '{
    "user": {
      "name": "Regular User",
      "email": "user@example.com",
      "password": "password123",
      "password_confirmation": "password123"
    }
  }'

# Save the token from response
USER_TOKEN="<token_from_response>"

# Create admin (first user, then promote in console)
curl -X POST http://localhost:3000/api/v1/auth/signup \
  -H "Content-Type: application/json" \
  -d '{
    "user": {
      "name": "Admin User",
      "email": "admin@example.com",
      "password": "admin123",
      "password_confirmation": "admin123"
    }
  }'

# In Rails console, promote to admin:
# User.find_by(email: "admin@example.com").admin!

# Login as admin to get token with admin role
curl -X POST http://localhost:3000/api/v1/auth/login \
  -H "Content-Type: application/json" \
  -d '{
    "email": "admin@example.com",
    "password": "admin123"
  }'

ADMIN_TOKEN="<token_from_response>"
```

#### 2. Test admin endpoints

```bash
# Try to access admin endpoint as regular user (should fail)
curl http://localhost:3000/api/v1/admin/users \
  -H "Authorization: Bearer $USER_TOKEN"

# Access admin endpoint as admin (should succeed)
curl http://localhost:3000/api/v1/admin/users \
  -H "Authorization: Bearer $ADMIN_TOKEN"
```

#### 3. Test role updates

```bash
# Admin changes user role to moderator
curl -X PATCH http://localhost:3000/api/v1/admin/users/1 \
  -H "Authorization: Bearer $ADMIN_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "user": {
      "role": "moderator"
    }
  }'
```

---

## Comparison with Laravel

### Role Definition

**Laravel (with Spatie Permission):**
```php
// Install package
composer require spatie/laravel-permission

// Define roles in seeder
use Spatie\Permission\Models\Role;

Role::create(['name' => 'user']);
Role::create(['name' => 'moderator']);
Role::create(['name' => 'admin']);

// Assign role to user
$user->assignRole('admin');

// Check role
$user->hasRole('admin');
```

**Rails (this implementation):**
```ruby
# Define enum in model
enum :role, { guest: 0, user: 1, moderator: 2, admin: 3 }

# Assign role
user.admin!
# or
user.update(role: :admin)

# Check role
user.admin?
user.has_role?(:admin)
```

---

### Middleware/Authorization

**Laravel:**
```php
// Route middleware
Route::middleware(['auth', 'role:admin'])->group(function () {
    Route::get('/admin/users', [UserController::class, 'index']);
});

// In controller
public function __construct() {
    $this->middleware('role:admin');
}

// Gates and policies
Gate::define('update-post', function ($user, $post) {
    return $user->id === $post->user_id || $user->hasRole('admin');
});

// Check in controller
$this->authorize('update-post', $post);
```

**Rails:**
```ruby
# Controller concerns (like middleware)
class Api::V1::Admin::UsersController < ApplicationController
  include Authenticable
  include Authorizable

  before_action :authenticate_request!
  before_action -> { authorize_admin! }
end

# Authorization methods (like policies)
def update
  authorize_owner_or_moderator!(post)
  post.update!(post_params)
end
```

---

### Key Differences

| Feature | Laravel | Rails (This Guide) |
|---------|---------|-------------------|
| **Storage** | Separate roles table | Enum integer column |
| **Package** | spatie/laravel-permission | Built-in enum |
| **Authorization** | Middleware + Gates | Concerns + before_action |
| **Role Check** | `hasRole('admin')` | `admin?` or `has_role?(:admin)` |
| **Multiple Roles** | Yes (many-to-many) | No (single role per user) |
| **Permissions** | Separate from roles | Implicit in role hierarchy |
| **Flexibility** | Very flexible | Simpler, less flexible |

**When to use each approach:**

- **Rails enum (this guide)**: Simple apps with fixed role hierarchy
- **Separate table**: Complex apps with dynamic roles and permissions

---

## Advanced: Multiple Roles (Optional)

If you need multiple roles per user, consider using a separate roles table:

```ruby
# Migration
create_table :roles do |t|
  t.string :name, null: false
  t.timestamps
end

create_table :user_roles do |t|
  t.references :user, null: false, foreign_key: true
  t.references :role, null: false, foreign_key: true
  t.timestamps
end

# Models
class User < ApplicationRecord
  has_many :user_roles
  has_many :roles, through: :user_roles

  def has_role?(role_name)
    roles.exists?(name: role_name.to_s)
  end
end

class Role < ApplicationRecord
  has_many :user_roles
  has_many :users, through: :user_roles
end
```

---

## Best Practices

1. **Default to Least Privilege**: New users should have minimal permissions
2. **Use Role Hierarchy**: Design roles in ascending order of privilege
3. **Check Authorization Early**: Use `before_action` callbacks
4. **Clear Error Messages**: Tell users what role is required
5. **Audit Role Changes**: Log when user roles are modified
6. **Secure Admin Functions**: Always require authentication + admin role
7. **Test All Roles**: Write tests for each role's access
8. **Don't Hardcode Roles**: Use constants or enums

---

## Security Considerations

### 1. Prevent Privilege Escalation

Don't allow users to set their own role during signup:

```ruby
# DON'T allow role in signup params
def signup_params
  params.require(:user).permit(:name, :email, :password, :password_confirmation)
  # NOT :role
end
```

### 2. Validate Role Changes

Only admins should change roles:

```ruby
# Admin controller
def update
  authorize_admin!  # Ensure only admins can change roles
  user.update!(user_params)
end
```

### 3. Prevent Self-Demotion

Admins shouldn't be able to remove their own admin access:

```ruby
def destroy
  user = User.find(params[:id])

  if user.id == current_user.id
    render json: { error: "Cannot delete your own account" },
           status: :unprocessable_entity
    return
  end

  user.destroy
end
```

### 4. Include Role in JWT

Store role in JWT to avoid database queries:

```ruby
token = JsonWebToken.encode(user_id: user.id, role: user.role)
```

**Note**: If user role changes, they need to login again for new token.

---

## Troubleshooting

### Issue: "Forbidden" error even though I'm admin

**Solution**: Login again to get a new token with updated role:

```bash
curl -X POST http://localhost:3000/api/v1/auth/login \
  -H "Content-Type: application/json" \
  -d '{"email": "admin@example.com", "password": "password"}'
```

---

### Issue: Can't change user role

**Problem**: Role not in permitted params

**Solution**: Add `:role` to strong params in admin controller:

```ruby
def user_params
  params.require(:user).permit(:role, :name, :email)
end
```

---

### Issue: All new users are guests instead of users

**Problem**: Default not set correctly

**Solution**: Check enum definition:

```ruby
enum :role, { guest: 0, user: 1, moderator: 2, admin: 3 }, default: :user
```

---

## Next Steps

1. **Add Permissions**: Implement fine-grained permissions within roles
2. **Audit Logging**: Track who accesses what resources
3. **Role-Based UI**: Show/hide UI elements based on role
4. **API Documentation**: Document required roles for each endpoint
5. **Testing**: Write controller tests for each role scenario

---

## Resources

- **Rails Enum**: https://api.rubyonrails.org/classes/ActiveRecord/Enum.html
- **Laravel Spatie Permission**: https://spatie.be/docs/laravel-permission
- **RBAC Overview**: https://en.wikipedia.org/wiki/Role-based_access_control

---

**Happy coding! 🚀**
