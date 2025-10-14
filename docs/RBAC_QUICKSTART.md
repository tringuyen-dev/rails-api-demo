# RBAC Quick Start Guide

Get started with Role-Based Access Control in 5 minutes!

---

## Prerequisites

Make sure your Rails API is running:

```bash
docker-compose up
```

The seed file has created test users with different roles:
- **Admin**: admin@example.com (password: password123)
- **Moderator**: moderator@example.com (password: password123)
- **User**: john@example.com (password: password123)
- **User**: jane@example.com (password: password123)

---

## Step 1: Login as Different Users

### Login as Admin

```bash
curl -X POST http://localhost:3000/api/v1/auth/login \
  -H "Content-Type: application/json" \
  -d '{
    "email": "admin@example.com",
    "password": "password123"
  }'
```

Save the token from the response:
```bash
ADMIN_TOKEN="<paste_your_token_here>"
```

### Login as Regular User

```bash
curl -X POST http://localhost:3000/api/v1/auth/login \
  -H "Content-Type: application/json" \
  -d '{
    "email": "john@example.com",
    "password": "password123"
  }'
```

Save the token:
```bash
USER_TOKEN="<paste_your_token_here>"
```

### Login as Moderator

```bash
curl -X POST http://localhost:3000/api/v1/auth/login \
  -H "Content-Type: application/json" \
  -d '{
    "email": "moderator@example.com",
    "password": "password123"
  }'
```

Save the token:
```bash
MOD_TOKEN="<paste_your_token_here>"
```

---

## Step 2: Test Admin Endpoints

### Admin Can List All Users

```bash
curl http://localhost:3000/api/v1/admin/users \
  -H "Authorization: Bearer $ADMIN_TOKEN"
```

**Expected**: Success - List of all users

### Regular User Cannot Access Admin Endpoint

```bash
curl http://localhost:3000/api/v1/admin/users \
  -H "Authorization: Bearer $USER_TOKEN"
```

**Expected**: 403 Forbidden
```json
{
  "status": "error",
  "message": "Forbidden: You do not have permission to perform this action",
  "required_role": "admin",
  "your_role": "user"
}
```

---

## Step 3: Test Role Updates

### Admin Can Change User Roles

```bash
# Get Jane's user ID from the user list (usually ID 4)
# Promote Jane to moderator
curl -X PATCH http://localhost:3000/api/v1/admin/users/4 \
  -H "Authorization: Bearer $ADMIN_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "user": {
      "role": "moderator"
    }
  }'
```

**Expected**: Success - Jane is now a moderator

### Regular User Cannot Change Roles

```bash
curl -X PATCH http://localhost:3000/api/v1/admin/users/4 \
  -H "Authorization: Bearer $USER_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "user": {
      "role": "admin"
    }
  }'
```

**Expected**: 403 Forbidden

---

## Step 4: Test Post Moderation

### Create a Post as Regular User

```bash
curl -X POST http://localhost:3000/api/v1/posts \
  -H "Authorization: Bearer $USER_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "post": {
      "title": "My Test Post",
      "body": "This is a test post",
      "published": true
    }
  }'
```

Save the post ID from response (let's say it's ID 5):
```bash
POST_ID=5
```

### User Can Edit Their Own Post

```bash
curl -X PATCH http://localhost:3000/api/v1/posts/$POST_ID \
  -H "Authorization: Bearer $USER_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "post": {
      "title": "Updated Title"
    }
  }'
```

**Expected**: Success

### Moderator Can Edit Any Post

```bash
# Moderator edits John's post (even though they don't own it)
curl -X PATCH http://localhost:3000/api/v1/posts/$POST_ID \
  -H "Authorization: Bearer $MOD_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "post": {
      "title": "Moderated by Moderator"
    }
  }'
```

**Expected**: Success - Moderators can edit any post

### Another User Cannot Edit Someone Else's Post

```bash
# Login as Jane (if not already)
curl -X POST http://localhost:3000/api/v1/auth/login \
  -H "Content-Type: application/json" \
  -d '{
    "email": "jane@example.com",
    "password": "password123"
  }'

JANE_TOKEN="<paste_token>"

# Jane tries to edit John's post
curl -X PATCH http://localhost:3000/api/v1/posts/$POST_ID \
  -H "Authorization: Bearer $JANE_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "post": {
      "title": "Trying to hack"
    }
  }'
```

**Expected**: 403 Forbidden - Only owner, moderators, or admins can edit

---

## Step 5: Test User Info

### Check Your Role

```bash
curl http://localhost:3000/api/v1/auth/me \
  -H "Authorization: Bearer $USER_TOKEN"
```

**Response:**
```json
{
  "status": "success",
  "data": {
    "user": {
      "id": 3,
      "name": "John Doe",
      "email": "john@example.com",
      "role": "user",
      "created_at": "2025-10-14T06:30:00.000Z",
      "updated_at": "2025-10-14T06:30:00.000Z"
    }
  }
}
```

---

## Step 6: Using Rails Console

For more advanced testing, use the Rails console:

```bash
docker-compose run --rm web rails console
```

### Test Role Methods

```ruby
# Get users
admin = User.find_by(email: "admin@example.com")
user = User.find_by(email: "john@example.com")
moderator = User.find_by(email: "moderator@example.com")

# Check roles
admin.role           # => "admin"
user.role            # => "user"

# Test role checking methods
user.has_role?(:admin)          # => false
user.has_role?(:user)           # => true
moderator.has_role?(:user)      # => true (moderator >= user)
admin.has_role?(:moderator)     # => true (admin >= moderator)

# Test moderator_or_above?
user.moderator_or_above?        # => false
moderator.moderator_or_above?   # => true
admin.moderator_or_above?       # => true

# Test specific role checks
admin.admin?         # => true
user.admin?          # => false
moderator.moderator? # => true

# Change roles
user.moderator!      # Promote to moderator
user.role            # => "moderator"

user.user!           # Demote back to user
user.role            # => "user"
```

### Test Authorization Logic

```ruby
# Create a post
post = user.posts.create!(
  title: "Test Post",
  body: "Test Body",
  published: true
)

# Check ownership
post.user_id == user.id    # => true
post.user_id == admin.id   # => false

# But admin can still access due to role
admin.admin?               # => true
admin.moderator_or_above?  # => true
```

---

## Common RBAC Patterns

### Pattern 1: Admin-Only Actions

```ruby
# In controller
before_action -> { authorize_admin! }
```

### Pattern 2: Owner or Moderator

```ruby
# In controller
def update
  post = Post.find(params[:id])
  authorize_owner_or_moderator!(post)
  post.update!(post_params)
end
```

### Pattern 3: Conditional Logic

```ruby
# In controller
def index
  posts = if current_user.admin?
            Post.all  # Admins see everything
          else
            Post.where(published: true)  # Users see only published
          end
  render json: { data: posts }
end
```

---

## Role Hierarchy

```
Admin (level 3)
  ├─ Full system access
  ├─ Can manage all users
  └─ Can moderate all content

Moderator (level 2)
  ├─ Can moderate content
  ├─ Can edit/delete any post
  └─ All user permissions

User (level 1)
  ├─ Can create posts
  ├─ Can edit own posts
  └─ Standard access

Guest (level 0)
  └─ Read-only access
```

---

## Testing Checklist

- [ ] Admin can access `/api/v1/admin/users`
- [ ] Regular user cannot access `/api/v1/admin/users`
- [ ] Admin can change user roles
- [ ] Regular user cannot change roles
- [ ] User can edit their own posts
- [ ] User cannot edit others' posts
- [ ] Moderator can edit any post
- [ ] Admin can delete any user (except themselves)
- [ ] Role is included in JWT token
- [ ] Role is displayed in user info

---

## Troubleshooting

### Issue: "Forbidden" even though I should have access

**Solution**: Login again to get a fresh token with your current role:

```bash
curl -X POST http://localhost:3000/api/v1/auth/login \
  -H "Content-Type: application/json" \
  -d '{
    "email": "your@email.com",
    "password": "password123"
  }'
```

JWT tokens include the role at the time of login. If your role changes, you need a new token.

---

### Issue: Cannot access admin endpoints

**Solution**: Verify you're using the admin token:

```bash
# Decode your token to check the role (in Rails console)
decoded = JsonWebToken.decode("your_token_here")
decoded[:role]  # Should be "admin"
```

---

## Next Steps

- Read the full [RBAC_GUIDE.md](RBAC_GUIDE.md) for detailed documentation
- Implement custom role-based logic in your controllers
- Add more roles or permissions as needed
- Write tests for your authorization logic

---

**Happy testing! 🚀**
