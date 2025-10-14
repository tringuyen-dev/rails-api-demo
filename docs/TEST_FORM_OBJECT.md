# Testing the Form Object Pattern

## Quick Test in Rails Console

Open Rails console and try these examples:

```bash
rails console
```

### Example 1: Valid Form

```ruby
# Create a valid form
form = PostForm.new(
  title: "Learning Rails Form Objects",
  body: "This is a great way to separate validation from models",
  author: "John Doe",
  published: true
)

# Check if valid
form.valid?  # => true

# Save it
form.save  # => Creates a new Post

# Check the attributes
form.attributes
# => {
#   title: "Learning Rails Form Objects",
#   body: "This is a great way to separate validation from models",
#   author: "John Doe",
#   published: true
# }
```

### Example 2: Invalid Form (Missing Title)

```ruby
# Create invalid form (title too short)
form = PostForm.new(
  title: "Hi",  # Too short! Minimum is 3 characters
  body: "Some content here",
  author: "Jane"
)

# Check validity
form.valid?  # => false

# See the errors
form.errors.full_messages
# => ["Title is too short (minimum is 3 characters)"]

# Try to save (will fail)
form.save  # => false
```

### Example 3: Custom Validation (Spam Detection)

```ruby
# Create form with spam in title
form = PostForm.new(
  title: "Click here for free money spam",  # Contains spam words!
  body: "This should not be allowed",
  author: "Spammer"
)

# Check validity
form.valid?  # => false

# See the errors
form.errors.full_messages
# => ["Title contains inappropriate content"]
```

### Example 4: Update Existing Post

```ruby
# Get an existing post
post = Post.first

# Create form with new data
form = PostForm.new(
  title: "Updated Title",
  body: "Updated body content",
  author: post.author,
  published: true
)

# Update the post
form.update(post)

# Verify
post.reload
post.title  # => "Updated Title"
```

### Example 5: Compare with Direct Model Creation

```ruby
# Without Form Object (old way)
post = Post.new(
  title: "Test",
  body: "Content",
  author: "John"
)
post.save
post.errors.full_messages  # Check model validations

# With Form Object (new way)
form = PostForm.new(
  title: "Test",
  body: "Content",
  author: "John"
)
form.save
form.errors.full_messages  # Check form validations
```

---

## Test via API

### Test with cURL

#### 1. Valid Request
```bash
curl -X POST http://localhost:3000/api/v1/posts \
  -H "Content-Type: application/json" \
  -d '{
    "post": {
      "title": "Form Object Test",
      "body": "Testing the form object pattern",
      "author": "Test User",
      "published": true
    }
  }' | python3 -m json.tool
```

Expected Response:
```json
{
  "status": "success",
  "message": "Post created successfully",
  "data": {
    "id": 5,
    "title": "Form Object Test",
    "body": "Testing the form object pattern",
    "author": "Test User",
    "published": true,
    "created_at": "2025-10-10T08:00:00.000Z",
    "updated_at": "2025-10-10T08:00:00.000Z"
  }
}
```

#### 2. Invalid Request (Title Too Short)
```bash
curl -X POST http://localhost:3000/api/v1/posts \
  -H "Content-Type: application/json" \
  -d '{
    "post": {
      "title": "Hi",
      "body": "Testing validation",
      "author": "Test User"
    }
  }' | python3 -m json.tool
```

Expected Response:
```json
{
  "status": "error",
  "errors": [
    "Title is too short (minimum is 3 characters)"
  ]
}
```

#### 3. Invalid Request (Spam Content)
```bash
curl -X POST http://localhost:3000/api/v1/posts \
  -H "Content-Type: application/json" \
  -d '{
    "post": {
      "title": "Click here for spam",
      "body": "This is spam content",
      "author": "Spammer"
    }
  }' | python3 -m json.tool
```

Expected Response:
```json
{
  "status": "error",
  "errors": [
    "Title contains inappropriate content"
  ]
}
```

#### 4. Invalid Request (Missing Required Fields)
```bash
curl -X POST http://localhost:3000/api/v1/posts \
  -H "Content-Type: application/json" \
  -d '{
    "post": {
      "title": ""
    }
  }' | python3 -m json.tool
```

Expected Response:
```json
{
  "status": "error",
  "errors": [
    "Title can't be blank",
    "Body can't be blank",
    "Body is too short (minimum is 10 characters)",
    "Author can't be blank"
  ]
}
```

---

## Testing Different Validation Patterns

### Pattern 1: Model Validation (Current Setup)

```ruby
# Uses validations defined in app/models/post.rb
post = Post.new(title: "Hi")
post.valid?  # => false (model validation)
```

### Pattern 2: Form Object (Separation of Concerns)

```ruby
# Uses validations defined in app/forms/post_form.rb
form = PostForm.new(title: "Hi")
form.valid?  # => false (form validation)
```

### Pattern 3: Service Object

```ruby
# Uses validations defined in app/services/post_creator_service.rb
service = PostCreatorService.new(title: "Hi", body: "Content", author: "John")
service.call  # => false (service validation)
service.errors.full_messages
```

### Pattern 4: Contract (Custom Validator)

```ruby
# Uses validations defined in app/contracts/post_contract.rb
contract = PostContract.new
contract.valid?(title: "Hi", body: "Content", author: "John")
# => false (contract validation)
```

---

## Comparison Test

Run this in Rails console to see all patterns:

```ruby
# Test data
invalid_params = {
  title: "Hi",  # Too short
  body: "Short",  # Too short
  author: "John"
}

puts "\n=== Pattern 1: Model Validation ==="
post = Post.new(invalid_params)
puts "Valid? #{post.valid?}"
puts "Errors: #{post.errors.full_messages}"

puts "\n=== Pattern 2: Form Object ==="
form = PostForm.new(invalid_params)
puts "Valid? #{form.valid?}"
puts "Errors: #{form.errors.full_messages}"

puts "\n=== Pattern 3: Service Object ==="
service = PostCreatorService.new(invalid_params)
result = service.call
puts "Success? #{result}"
puts "Errors: #{service.errors.full_messages}"

puts "\n=== Pattern 4: Contract ==="
contract = PostContract.new
is_valid = contract.valid?(invalid_params)
puts "Valid? #{is_valid}"
puts "Errors: #{contract.error_messages}"
```

---

## Performance Test

Compare performance of different patterns:

```ruby
require 'benchmark'

params = {
  title: "Valid Title",
  body: "Valid body content with enough characters",
  author: "John Doe",
  published: true
}

n = 1000

Benchmark.bm do |x|
  x.report("Model validation:") do
    n.times { Post.new(params).valid? }
  end

  x.report("Form object:") do
    n.times { PostForm.new(params).valid? }
  end

  x.report("Service object:") do
    n.times { PostCreatorService.new(params).valid? }
  end
end
```

---

## Integration Test Example

Create a test file to automate testing:

```ruby
# test/integration/post_form_test.rb

require 'test_helper'

class PostFormTest < ActionDispatch::IntegrationTest
  test "creates post with valid data" do
    post_params = {
      title: "Integration Test",
      body: "Testing form object integration",
      author: "Test User",
      published: true
    }

    form = PostForm.new(post_params)
    assert form.valid?
    assert form.save

    post = Post.last
    assert_equal "Integration Test", post.title
  end

  test "fails with invalid data" do
    post_params = {
      title: "Hi",  # Too short
      body: "Content",
      author: "User"
    }

    form = PostForm.new(post_params)
    assert_not form.valid?
    assert_not form.save
    assert form.errors[:title].present?
  end

  test "detects spam content" do
    post_params = {
      title: "Click here for spam",
      body: "Spam content",
      author: "Spammer"
    }

    form = PostForm.new(post_params)
    assert_not form.valid?
    assert_includes form.errors.full_messages, "Title contains inappropriate content"
  end
end
```

Run tests:
```bash
rails test test/integration/post_form_test.rb
```

---

## Summary

You now have:

1. ✅ **Form Object** - Like Laravel's FormRequest
2. ✅ **Service Object** - For complex operations
3. ✅ **Contract** - Custom validation logic
4. ✅ **Tests** - Console and API examples

All patterns achieve the same goal as Laravel's DTO/FormRequest:
- Separate validation from models
- Reusable and testable
- Clean architecture

Try them out and choose what works best for your use case!
