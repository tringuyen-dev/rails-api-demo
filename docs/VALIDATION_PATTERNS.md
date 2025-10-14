# Rails Validation Patterns (For Laravel Developers)

## Overview

In Laravel, you typically use **FormRequest** classes or **DTOs** for validation. Rails has several equivalent patterns:

1. **Model Validations** (default Rails way)
2. **Form Objects** (closest to Laravel FormRequest)
3. **Service Objects** (business logic + validation)
4. **Contracts/Validators** (using gems like dry-validation)
5. **Strong Parameters** (security layer)

---

## Pattern Comparison

### Laravel Approach

```php
// Laravel FormRequest
class StorePostRequest extends FormRequest
{
    public function rules()
    {
        return [
            'title' => 'required|min:3|max:100',
            'body' => 'required|min:10',
            'author' => 'required|string',
            'published' => 'boolean',
        ];
    }

    public function messages()
    {
        return [
            'title.required' => 'The title field is required.',
        ];
    }
}

// Controller
class PostController extends Controller
{
    public function store(StorePostRequest $request)
    {
        // Validation happens automatically
        $post = Post::create($request->validated());
        return new PostResource($post);
    }
}
```

---

## Rails Pattern 1: Model Validations (Default)

**When to use:** Simple CRUD apps, validations are business rules

```ruby
# app/models/post.rb
class Post < ApplicationRecord
  validates :title, presence: true, length: { minimum: 3, maximum: 100 }
  validates :body, presence: true, length: { minimum: 10 }
  validates :author, presence: true
  validates :published, inclusion: { in: [true, false] }

  # Custom validation
  validate :title_cannot_contain_spam

  private

  def title_cannot_contain_spam
    spam_words = ['spam', 'click here']
    if spam_words.any? { |word| title&.downcase&.include?(word) }
      errors.add(:title, "contains inappropriate content")
    end
  end
end

# Controller
class Api::V1::PostsController < ApplicationController
  def create
    @post = Post.new(post_params)

    if @post.save
      render json: { data: @post }, status: :created
    else
      render json: { errors: @post.errors.full_messages },
             status: :unprocessable_entity
    end
  end

  private

  def post_params
    params.require(:post).permit(:title, :body, :author, :published)
  end
end
```

**Pros:**
- Simple and Rails-idiomatic
- Works with ActiveRecord callbacks
- Less code

**Cons:**
- Mixes validation with business logic
- Hard to have different validations for different contexts
- Not as reusable

---

## Rails Pattern 2: Form Objects (Like Laravel FormRequest)

**When to use:** Different validation rules for create/update, complex forms

```ruby
# app/forms/post_form.rb
class PostForm
  include ActiveModel::Model
  include ActiveModel::Validations

  attr_accessor :title, :body, :author, :published

  # Validations (like Laravel's rules())
  validates :title, presence: true, length: { minimum: 3, maximum: 100 }
  validates :body, presence: true, length: { minimum: 10 }
  validates :author, presence: true

  # Custom validation
  validate :title_cannot_contain_spam

  def initialize(params = {})
    @title = params[:title]
    @body = params[:body]
    @author = params[:author]
    @published = params[:published] || false
  end

  def save
    return false unless valid?

    post = Post.new(attributes)
    post.save
  end

  def update(post)
    return false unless valid?

    post.update(attributes)
  end

  def attributes
    {
      title: title,
      body: body,
      author: author,
      published: published
    }
  end

  private

  def title_cannot_contain_spam
    spam_words = ['spam', 'click here']
    if spam_words.any? { |word| title&.downcase&.include?(word) }
      errors.add(:title, "contains inappropriate content")
    end
  end
end

# Controller
class Api::V1::PostsController < ApplicationController
  def create
    form = PostForm.new(post_params)

    if form.valid? && form.save
      render json: { data: form.attributes }, status: :created
    else
      render json: { errors: form.errors.full_messages },
             status: :unprocessable_entity
    end
  end

  private

  def post_params
    params.require(:post).permit(:title, :body, :author, :published)
  end
end
```

**Pros:**
- ✅ Most similar to Laravel FormRequest
- Separates validation from model
- Reusable and testable
- Can have different forms for different contexts

**Cons:**
- More boilerplate
- Need to maintain separate classes

---

## Rails Pattern 3: Service Objects

**When to use:** Complex business logic, multiple model operations, side effects

```ruby
# app/services/post_creator_service.rb
class PostCreatorService
  include ActiveModel::Validations

  attr_reader :params, :post, :errors

  validates :title, presence: true, length: { minimum: 3, maximum: 100 }
  validates :body, presence: true, length: { minimum: 10 }
  validates :author, presence: true

  def initialize(params)
    @params = params
    @title = params[:title]
    @body = params[:body]
    @author = params[:author]
    @published = params[:published] || false
  end

  def call
    return false unless valid?

    create_post
    send_notification if @post.persisted?
    log_activity

    @post.persisted?
  end

  attr_reader :title, :body, :author, :published

  private

  def create_post
    @post = Post.create(
      title: @title,
      body: @body,
      author: @author,
      published: @published
    )
  end

  def send_notification
    # Send email, push notification, etc.
    NotificationMailer.new_post(@post).deliver_later
  end

  def log_activity
    # Log to external service
    ActivityLogger.log("Post created: #{@post.id}")
  end
end

# Controller
class Api::V1::PostsController < ApplicationController
  def create
    service = PostCreatorService.new(post_params)

    if service.call
      render json: { data: service.post }, status: :created
    else
      render json: { errors: service.errors.full_messages },
             status: :unprocessable_entity
    end
  end

  private

  def post_params
    params.require(:post).permit(:title, :body, :author, :published)
  end
end
```

**Pros:**
- Great for complex operations
- Encapsulates business logic
- Easy to test
- Single Responsibility Principle

**Cons:**
- Can be overkill for simple CRUD
- More files to manage

---

## Rails Pattern 4: Dry-Validation (Like Laravel Validator)

**When to use:** Complex validation rules, nested data structures

```ruby
# Gemfile
gem 'dry-validation'

# app/contracts/post_contract.rb
class PostContract < Dry::Validation::Contract
  params do
    required(:title).filled(:string, min_size?: 3, max_size?: 100)
    required(:body).filled(:string, min_size?: 10)
    required(:author).filled(:string)
    optional(:published).filled(:bool)
  end

  # Cross-field validation
  rule(:title, :body) do
    if values[:title] == values[:body]
      key(:body).failure('must be different from title')
    end
  end

  # Custom rule
  rule(:title) do
    spam_words = ['spam', 'click here']
    if spam_words.any? { |word| value.downcase.include?(word) }
      key.failure('contains inappropriate content')
    end
  end
end

# Controller
class Api::V1::PostsController < ApplicationController
  def create
    contract = PostContract.new
    result = contract.call(post_params.to_h)

    if result.success?
      post = Post.create(result.to_h)
      render json: { data: post }, status: :created
    else
      render json: { errors: result.errors.to_h },
             status: :unprocessable_entity
    end
  end

  private

  def post_params
    params.require(:post).permit(:title, :body, :author, :published)
  end
end
```

**Pros:**
- ✅ Very similar to Laravel's Validator
- Powerful DSL
- Type coercion built-in
- Great for complex schemas

**Cons:**
- External dependency
- Learning curve
- Different syntax from Rails conventions

---

## Comparison Table

| Pattern | Laravel Equivalent | Complexity | Use Case |
|---------|-------------------|------------|----------|
| Model Validations | Model `$rules` | ⭐ Low | Simple CRUD |
| Form Objects | FormRequest | ⭐⭐ Medium | Different validation contexts |
| Service Objects | Service classes | ⭐⭐⭐ Medium-High | Complex business logic |
| Dry-Validation | Validator | ⭐⭐ Medium | Complex schemas |
| Strong Parameters | Middleware | ⭐ Low | Security (mass assignment) |

---

## Real-World Usage Patterns

### Pattern 1: Simple API (Model Validations)
```
app/
├── models/
│   └── post.rb (with validations)
└── controllers/
    └── api/v1/posts_controller.rb
```

### Pattern 2: Complex App (Form Objects + Services)
```
app/
├── models/
│   └── post.rb (no validations, just associations)
├── forms/
│   ├── post_create_form.rb
│   └── post_update_form.rb
├── services/
│   ├── post_creator_service.rb
│   └── post_publisher_service.rb
└── controllers/
    └── api/v1/posts_controller.rb
```

### Pattern 3: Enterprise App (All Patterns)
```
app/
├── models/
│   └── post.rb
├── forms/
│   └── post_form.rb
├── services/
│   └── post_creator_service.rb
├── contracts/
│   └── post_contract.rb
└── controllers/
    └── api/v1/posts_controller.rb
```

---

## Which Pattern Should You Use?

### Use **Model Validations** when:
- Building a simple CRUD API
- Validations are core business rules
- You're starting a new Rails project
- **Laravel equivalent:** Basic Model `$rules`

### Use **Form Objects** when:
- Different validation rules for create/update
- Handling complex forms with nested attributes
- Want to separate validation from models
- **Laravel equivalent:** FormRequest classes ✅

### Use **Service Objects** when:
- Complex business logic (multiple models)
- Side effects (emails, notifications, logging)
- Transaction management
- **Laravel equivalent:** Service classes

### Use **Dry-Validation** when:
- Very complex validation schemas
- Need type coercion
- Working with external APIs
- **Laravel equivalent:** Validator class ✅

---

## Migration Guide: Laravel → Rails

### Laravel FormRequest → Rails Form Object

**Laravel:**
```php
class StorePostRequest extends FormRequest
{
    public function rules()
    {
        return [
            'title' => 'required|min:3|max:100',
            'body' => 'required',
        ];
    }

    public function authorize()
    {
        return true;
    }
}

// Controller
public function store(StorePostRequest $request)
{
    $post = Post::create($request->validated());
}
```

**Rails (Form Object):**
```ruby
class PostForm
  include ActiveModel::Model
  include ActiveModel::Validations

  attr_accessor :title, :body, :author, :published

  validates :title, presence: true, length: { minimum: 3, maximum: 100 }
  validates :body, presence: true

  def save
    return false unless valid?
    Post.create(attributes)
  end

  def attributes
    { title: title, body: body, author: author, published: published }
  end
end

# Controller
def create
  form = PostForm.new(post_params)
  if form.save
    render json: { data: form.attributes }
  else
    render json: { errors: form.errors.full_messages }
  end
end
```

---

## Code Examples in This Project

1. **Model Validations:** [app/models/post.rb](app/models/post.rb)
2. **Form Object:** [app/forms/post_form.rb](app/forms/post_form.rb)
3. **Service Object:** [app/services/post_creator_service.rb](app/services/post_creator_service.rb)
4. **Contract:** [app/contracts/post_contract.rb](app/contracts/post_contract.rb)
5. **Controller with Form:** [app/controllers/api/v1/posts_with_form_controller.rb](app/controllers/api/v1/posts_with_form_controller.rb)

---

## Testing Validation

### Form Object Test (RSpec)
```ruby
# spec/forms/post_form_spec.rb
RSpec.describe PostForm do
  describe 'validations' do
    it 'is valid with valid attributes' do
      form = PostForm.new(
        title: 'Valid Title',
        body: 'Valid body content',
        author: 'John'
      )
      expect(form).to be_valid
    end

    it 'is invalid without a title' do
      form = PostForm.new(body: 'Content', author: 'John')
      expect(form).not_to be_valid
      expect(form.errors[:title]).to include("can't be blank")
    end
  end
end
```

---

## Recommended Approach for Laravel Developers

**Start with:** Form Objects (closest to Laravel FormRequest)

```ruby
# 1. Create form object
class PostForm
  include ActiveModel::Model
  validates :title, presence: true

  def save
    Post.create(attributes) if valid?
  end
end

# 2. Use in controller
def create
  form = PostForm.new(post_params)

  if form.valid? && form.save
    render json: { data: form.attributes }
  else
    render json: { errors: form.errors.full_messages }
  end
end
```

**Then graduate to:** Service Objects for complex operations

---

## Popular Gems

1. **dry-validation** - Schema validation (like Laravel Validator)
2. **dry-schema** - Data coercion and validation
3. **reform** - Form objects framework
4. **active_interaction** - Service objects framework
5. **trailblazer** - Full architecture framework

---

## Summary

| You Want | Use This |
|----------|----------|
| Laravel FormRequest | Form Objects ✅ |
| Laravel Validator | Dry-Validation |
| Laravel Service | Service Objects |
| Simple validation | Model Validations |

**My recommendation for Laravel devs:** Start with **Form Objects** - they're the most familiar pattern and map 1:1 with Laravel's FormRequest classes.

Happy validating! 🎯
