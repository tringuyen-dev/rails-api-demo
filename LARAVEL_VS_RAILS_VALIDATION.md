# Laravel vs Rails: Validation Patterns Side-by-Side

## The Question

**"In Laravel, we usually create DTO classes for validation with custom rules instead of validating directly in the Models, is this also a thing in Rails?"**

**Short Answer:** Yes! Rails developers use **Form Objects**, **Service Objects**, or validation gems like **dry-validation** for this purpose.

---

## Laravel Approach (FormRequest/DTO)

### Laravel Code Structure

```
app/
├── Models/
│   └── Post.php                    # No validation rules
├── Http/
│   ├── Controllers/
│   │   └── PostController.php
│   └── Requests/
│       ├── StorePostRequest.php    # ✅ Validation here
│       └── UpdatePostRequest.php
└── Services/
    └── PostService.php             # Complex business logic
```

### Laravel FormRequest Example

```php
<?php
// app/Http/Requests/StorePostRequest.php

namespace App\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;

class StorePostRequest extends FormRequest
{
    public function authorize()
    {
        return true;
    }

    public function rules()
    {
        return [
            'title' => 'required|string|min:3|max:100',
            'body' => 'required|string|min:10',
            'author' => 'required|string',
            'published' => 'boolean',
        ];
    }

    public function messages()
    {
        return [
            'title.required' => 'The title is required.',
            'title.min' => 'Title must be at least 3 characters.',
        ];
    }

    public function withValidator($validator)
    {
        $validator->after(function ($validator) {
            if ($this->containsSpam($this->title)) {
                $validator->errors()->add('title', 'Title contains spam.');
            }
        });
    }

    private function containsSpam($text)
    {
        $spamWords = ['spam', 'click here'];
        return str_contains(strtolower($text), $spamWords);
    }
}
```

### Laravel Controller

```php
<?php
// app/Http/Controllers/PostController.php

namespace App\Http\Controllers;

use App\Models\Post;
use App\Http\Requests\StorePostRequest;
use App\Http\Resources\PostResource;

class PostController extends Controller
{
    public function store(StorePostRequest $request)
    {
        // Validation happens automatically via FormRequest
        $post = Post::create($request->validated());

        return new PostResource($post);
    }
}
```

### Laravel Model (Clean, No Validations)

```php
<?php
// app/Models/Post.php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class Post extends Model
{
    protected $fillable = [
        'title',
        'body',
        'author',
        'published',
    ];

    protected $casts = [
        'published' => 'boolean',
    ];

    // Relationships
    public function comments()
    {
        return $this->hasMany(Comment::class);
    }

    // Business logic methods
    public function publish()
    {
        $this->published = true;
        $this->save();
    }
}
```

---

## Rails Equivalent (Form Objects)

### Rails Code Structure

```
app/
├── models/
│   └── post.rb                     # No validation rules
├── controllers/
│   └── api/v1/
│       └── posts_controller.rb
├── forms/
│   ├── post_create_form.rb         # ✅ Validation here (like FormRequest)
│   └── post_update_form.rb
└── services/
    └── post_creator_service.rb     # Complex business logic
```

### Rails Form Object Example (Like Laravel FormRequest)

```ruby
# app/forms/post_form.rb

class PostForm
  include ActiveModel::Model
  include ActiveModel::Validations

  # Attributes (like Laravel's DTO properties)
  attr_accessor :title, :body, :author, :published

  # Validation rules (like Laravel's rules() method)
  validates :title, presence: true,
                    length: { minimum: 3, maximum: 100 }
  validates :body, presence: true,
                   length: { minimum: 10 }
  validates :author, presence: true
  validates :published, inclusion: { in: [true, false] }

  # Custom validation (like Laravel's withValidator)
  validate :title_cannot_contain_spam

  # Initialize with params
  def initialize(params = {})
    @title = params[:title]
    @body = params[:body]
    @author = params[:author]
    @published = params[:published] || false
  end

  # Save method (creates Post if valid)
  def save
    return false unless valid?

    post = Post.create(attributes)
    post.persisted?
  end

  # Update method
  def update(post)
    return false unless valid?

    post.update(attributes)
  end

  # Return validated attributes (like Laravel's validated())
  def attributes
    {
      title: title,
      body: body,
      author: author,
      published: published
    }
  end

  private

  # Custom validation method
  def title_cannot_contain_spam
    spam_words = ['spam', 'click here']
    if spam_words.any? { |word| title&.downcase&.include?(word) }
      errors.add(:title, 'contains spam content')
    end
  end
end
```

### Rails Controller

```ruby
# app/controllers/api/v1/posts_controller.rb

class Api::V1::PostsController < ApplicationController
  def create
    # Use Form Object (like Laravel's FormRequest)
    form = PostForm.new(post_params)

    if form.valid? && form.save
      render json: {
        status: 'success',
        data: form.attributes
      }, status: :created
    else
      # Return validation errors (like Laravel)
      render json: {
        status: 'error',
        errors: form.errors.full_messages
      }, status: :unprocessable_entity
    end
  end

  private

  # Strong parameters (security layer)
  def post_params
    params.require(:post).permit(:title, :body, :author, :published)
  end
end
```

### Rails Model (Clean, No Validations)

```ruby
# app/models/post.rb

class Post < ApplicationRecord
  # Relationships (like Laravel's relationships)
  has_many :comments, dependent: :destroy

  # Scopes (like Laravel's query scopes)
  scope :published, -> { where(published: true) }
  scope :recent, -> { order(created_at: :desc) }

  # Business logic methods
  def publish!
    update(published: true)
  end

  def unpublish!
    update(published: false)
  end
end
```

---

## Side-by-Side Comparison

| Feature | Laravel | Rails |
|---------|---------|-------|
| **Validation Class** | `StorePostRequest extends FormRequest` | `PostForm include ActiveModel::Model` |
| **Define Rules** | `rules()` method | `validates` macros |
| **Custom Validation** | `withValidator()` or custom rules | `validate :method_name` |
| **Usage in Controller** | Type-hint in method signature | Instantiate manually |
| **Get Validated Data** | `$request->validated()` | `form.attributes` |
| **Error Messages** | `$validator->errors()` | `form.errors.full_messages` |
| **Model** | Clean, no validations | Clean, no validations |
| **Authorization** | `authorize()` method | Use `before_action` or Pundit gem |

---

## Quick Reference

### Laravel FormRequest
```php
class StorePostRequest extends FormRequest
{
    public function rules() {
        return ['title' => 'required|min:3'];
    }
}

// Controller
public function store(StorePostRequest $request) {
    Post::create($request->validated());
}
```

### Rails Form Object (Equivalent)
```ruby
class PostForm
  include ActiveModel::Model
  validates :title, presence: true, length: { minimum: 3 }

  def save
    Post.create(attributes) if valid?
  end
end

# Controller
def create
  form = PostForm.new(post_params)
  form.save if form.valid?
end
```

---

## Response Examples

### Laravel Error Response
```json
{
  "message": "The given data was invalid.",
  "errors": {
    "title": [
      "The title field is required."
    ],
    "body": [
      "The body must be at least 10 characters."
    ]
  }
}
```

### Rails Error Response (Using Form Object)
```json
{
  "status": "error",
  "errors": [
    "Title can't be blank",
    "Body is too short (minimum is 10 characters)"
  ]
}
```

---

## Advanced Patterns

### Laravel: DTO with Validation

```php
<?php

namespace App\DTOs;

class PostData
{
    public function __construct(
        public string $title,
        public string $body,
        public string $author,
        public bool $published = false
    ) {}

    public static function fromRequest(Request $request): self
    {
        return new self(
            title: $request->validated('title'),
            body: $request->validated('body'),
            author: $request->validated('author'),
            published: $request->validated('published', false)
        );
    }
}

// Usage
$postData = PostData::fromRequest($request);
Post::create((array) $postData);
```

### Rails: Form Object with DTO-like Structure

```ruby
class PostData
  attr_reader :title, :body, :author, :published

  def initialize(title:, body:, author:, published: false)
    @title = title
    @body = body
    @author = author
    @published = published
  end

  def self.from_params(params)
    new(
      title: params[:title],
      body: params[:body],
      author: params[:author],
      published: params[:published] || false
    )
  end

  def to_h
    {
      title: title,
      body: body,
      author: author,
      published: published
    }
  end
end

# With validation wrapper
class PostForm
  include ActiveModel::Model
  validates :title, presence: true

  def initialize(params)
    @data = PostData.from_params(params)
  end

  def save
    Post.create(@data.to_h) if valid?
  end
end
```

---

## Testing

### Laravel FormRequest Test

```php
<?php

namespace Tests\Feature;

use Tests\TestCase;

class PostRequestTest extends TestCase
{
    public function test_title_is_required()
    {
        $response = $this->postJson('/api/posts', [
            'body' => 'Content',
            'author' => 'John'
        ]);

        $response->assertStatus(422)
                 ->assertJsonValidationErrors(['title']);
    }
}
```

### Rails Form Object Test

```ruby
# spec/forms/post_form_spec.rb

require 'rails_helper'

RSpec.describe PostForm do
  describe 'validations' do
    it 'requires title' do
      form = PostForm.new(body: 'Content', author: 'John')

      expect(form).not_to be_valid
      expect(form.errors[:title]).to include("can't be blank")
    end

    it 'is valid with all attributes' do
      form = PostForm.new(
        title: 'Valid Title',
        body: 'Valid content',
        author: 'John'
      )

      expect(form).to be_valid
    end
  end
end
```

---

## Summary

### ✅ Yes, Rails has the same pattern!

**Laravel:** Use `FormRequest` classes for validation

**Rails:** Use `Form Objects` with `ActiveModel::Model` for validation

Both approaches achieve the same goal:
- ✅ Keep models clean
- ✅ Separate validation logic
- ✅ Reusable validation rules
- ✅ Testable in isolation
- ✅ Different rules for different contexts

### Key Takeaway

If you're comfortable with Laravel's FormRequest pattern, **Rails Form Objects** will feel very familiar. They serve the same purpose and solve the same problems.

---

## Files in This Project

1. [app/forms/post_form.rb](app/forms/post_form.rb) - Form Object (like FormRequest)
2. [app/services/post_creator_service.rb](app/services/post_creator_service.rb) - Service Object
3. [app/contracts/post_contract.rb](app/contracts/post_contract.rb) - Contract/Validator
4. [app/models/post.rb](app/models/post.rb) - Model (can be with or without validations)
5. [VALIDATION_PATTERNS.md](VALIDATION_PATTERNS.md) - Detailed guide

---

Happy coding! 🚀
