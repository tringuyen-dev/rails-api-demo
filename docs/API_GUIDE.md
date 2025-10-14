# Rails API Demo - Complete Guide for Laravel/Symfony Developers

## Project Overview
This is a Rails 8.0 API-only application demonstrating RESTful endpoints for a blog system with Posts and Comments.

**Coming from Laravel/Symfony?** This guide highlights the similarities and differences to help you transition smoothly.

---

## Quick Start

```bash
# Install dependencies
bundle install

# Setup database
rails db:create db:migrate db:seed

# Start server
rails server
```

Server runs at: `http://localhost:3000`

---

## Architecture Comparison

### Directory Structure

| Rails | Laravel | Purpose |
|-------|---------|---------|
| `app/models/` | `app/Models/` | Eloquent/ActiveRecord models |
| `app/controllers/` | `app/Http/Controllers/` | Controllers |
| `config/routes.rb` | `routes/api.php` | Route definitions (ONE file!) |
| `db/migrate/` | `database/migrations/` | Database migrations |
| `db/seeds.rb` | `database/seeders/` | Database seeding |
| `Gemfile` | `composer.json` | Dependencies |
| `config/database.yml` | `.env` (DATABASE_URL) | Database config |

---

## Key Concepts

### 1. **ActiveRecord vs Eloquent**

Both are ORMs following Active Record pattern, but with syntax differences:

**Laravel (Eloquent):**
```php
// Model
class Post extends Model {
    protected $fillable = ['title', 'body', 'author'];

    public function comments() {
        return $this->hasMany(Comment::class);
    }
}

// Usage
$posts = Post::with('comments')->latest()->get();
$post = Post::findOrFail($id);
```

**Rails (ActiveRecord):**
```ruby
# Model
class Post < ApplicationRecord
  has_many :comments, dependent: :destroy

  validates :title, presence: true
end

# Usage
posts = Post.includes(:comments).order(created_at: :desc)
post = Post.find(params[:id])  # Raises ActiveRecord::RecordNotFound
```

### 2. **Routes**

**Laravel:**
```php
// routes/api.php
Route::apiResource('posts', PostController::class);
Route::apiResource('posts.comments', CommentController::class);
```

**Rails:**
```ruby
# config/routes.rb
namespace :api do
  namespace :v1 do
    resources :posts do
      resources :comments, only: [:index, :create, :update, :destroy]
    end
  end
end
```

### 3. **Controllers**

**Similarities:**
- RESTful action names: `index`, `show`, `create`, `update`, `destroy`
- Before filters/actions for setup
- Parameter validation

**Differences:**
- Rails uses **Strong Parameters** instead of FormRequest
- Rails uses instance variables (`@post`) instead of method parameters
- Rails renders JSON directly, no Resource classes needed

**Laravel:**
```php
public function index() {
    $posts = Post::with('comments')->latest()->get();
    return PostResource::collection($posts);
}

public function store(PostRequest $request) {
    $post = Post::create($request->validated());
    return new PostResource($post);
}
```

**Rails:**
```ruby
def index
  @posts = Post.includes(:comments).recent
  render json: { status: "success", data: @posts.as_json(include: :comments) }
end

def create
  @post = Post.new(post_params)

  if @post.save
    render json: { status: "success", data: @post }, status: :created
  else
    render json: { status: "error", errors: @post.errors.full_messages },
           status: :unprocessable_entity
  end
end

private

def post_params
  params.require(:post).permit(:title, :body, :author, :published)
end
```

### 4. **Validations**

**Laravel (FormRequest):**
```php
class PostRequest extends FormRequest {
    public function rules() {
        return [
            'title' => 'required|min:3|max:100',
            'body' => 'required',
            'author' => 'required',
        ];
    }
}
```

**Rails (Model Validations):**
```ruby
class Post < ApplicationRecord
  validates :title, presence: true, length: { minimum: 3, maximum: 100 }
  validates :body, presence: true
  validates :author, presence: true
end
```

### 5. **Migrations**

**Laravel:**
```php
public function up() {
    Schema::create('posts', function (Blueprint $table) {
        $table->id();
        $table->string('title');
        $table->text('body');
        $table->boolean('published')->default(false);
        $table->timestamps();
    });
}
```

**Rails:**
```ruby
class CreatePosts < ActiveRecord::Migration[8.0]
  def change
    create_table :posts do |t|
      t.string :title
      t.text :body
      t.boolean :published
      t.timestamps
    end
  end
end
```

---

## API Endpoints

### Posts

| Method | Endpoint | Description |
|--------|----------|-------------|
| GET | `/api/v1/posts` | List all posts with comments |
| GET | `/api/v1/posts/:id` | Get single post |
| POST | `/api/v1/posts` | Create new post |
| PATCH/PUT | `/api/v1/posts/:id` | Update post |
| DELETE | `/api/v1/posts/:id` | Delete post |

### Comments (Nested)

| Method | Endpoint | Description |
|--------|----------|-------------|
| GET | `/api/v1/posts/:post_id/comments` | List post comments |
| POST | `/api/v1/posts/:post_id/comments` | Create comment |
| PATCH/PUT | `/api/v1/posts/:post_id/comments/:id` | Update comment |
| DELETE | `/api/v1/posts/:post_id/comments/:id` | Delete comment |

---

## Example API Calls

### Get All Posts
```bash
curl http://localhost:3000/api/v1/posts
```

### Get Single Post
```bash
curl http://localhost:3000/api/v1/posts/1
```

### Create Post
```bash
curl -X POST http://localhost:3000/api/v1/posts \
  -H "Content-Type: application/json" \
  -d '{
    "post": {
      "title": "My New Post",
      "body": "Post content here",
      "author": "John Doe",
      "published": true
    }
  }'
```

### Update Post
```bash
curl -X PATCH http://localhost:3000/api/v1/posts/1 \
  -H "Content-Type: application/json" \
  -d '{
    "post": {
      "title": "Updated Title"
    }
  }'
```

### Delete Post
```bash
curl -X DELETE http://localhost:3000/api/v1/posts/1
```

### Create Comment
```bash
curl -X POST http://localhost:3000/api/v1/posts/1/comments \
  -H "Content-Type: application/json" \
  -d '{
    "comment": {
      "body": "Great post!",
      "author": "Jane Doe"
    }
  }'
```

---

## Important Rails Concepts

### 1. **Convention over Configuration**
Rails assumes naming conventions:
- Model `Post` → Table `posts` (automatic pluralization)
- `PostsController` → Route `/posts`
- Foreign key: `post_id` automatically references `posts.id`

### 2. **before_action (Like Laravel Middleware)**
```ruby
class PostsController < ApplicationController
  before_action :set_post, only: [:show, :update, :destroy]

  private

  def set_post
    @post = Post.find(params[:id])
  end
end
```

### 3. **Scopes (Like Laravel Query Scopes)**
```ruby
class Post < ApplicationRecord
  scope :published, -> { where(published: true) }
  scope :recent, -> { order(created_at: :desc) }
end

# Usage
Post.published.recent
```

### 4. **Strong Parameters (Security)**
Rails requires explicit parameter whitelisting:
```ruby
def post_params
  params.require(:post).permit(:title, :body, :author, :published)
end
```

### 5. **Associations**
```ruby
# One-to-Many
class Post < ApplicationRecord
  has_many :comments, dependent: :destroy
end

class Comment < ApplicationRecord
  belongs_to :post
end
```

---

## Common Rails Commands

```bash
# Generate model + migration
rails generate model Post title:string body:text

# Generate controller
rails generate controller Api::V1::Posts

# Database commands
rails db:create          # Create database
rails db:migrate         # Run migrations
rails db:rollback        # Rollback last migration
rails db:seed            # Seed database
rails db:reset           # Drop, create, migrate, seed

# Server
rails server             # Start server (port 3000)
rails server -p 4000     # Start on different port

# Console (like Laravel's tinker)
rails console            # Interactive Ruby console with app loaded

# Routes
rails routes             # List all routes
rails routes | grep api  # Filter routes

# Other
bundle install           # Install dependencies (like composer install)
bundle update            # Update dependencies
```

---

## File Organization

### Models
Location: `app/models/`

Example: `app/models/post.rb`
```ruby
class Post < ApplicationRecord
  has_many :comments, dependent: :destroy
  validates :title, presence: true
  scope :published, -> { where(published: true) }
end
```

### Controllers
Location: `app/controllers/api/v1/`

Example: `app/controllers/api/v1/posts_controller.rb`
```ruby
class Api::V1::PostsController < ApplicationController
  def index
    @posts = Post.all
    render json: { data: @posts }
  end
end
```

### Routes
Location: `config/routes.rb`

```ruby
Rails.application.routes.draw do
  namespace :api do
    namespace :v1 do
      resources :posts
    end
  end
end
```

---

## Testing with Rails Console

```bash
rails console
```

```ruby
# Create
post = Post.create(title: "Test", body: "Content", author: "Me", published: true)

# Read
posts = Post.all
post = Post.find(1)
post = Post.find_by(title: "Test")

# Update
post.update(title: "New Title")
post.title = "Another Title"
post.save

# Delete
post.destroy

# Associations
post.comments
post.comments.create(body: "Comment", author: "User")

# Queries
Post.where(published: true)
Post.order(created_at: :desc)
Post.includes(:comments)
```

---

## Key Differences Summary

| Feature | Laravel | Rails |
|---------|---------|-------|
| **Config** | Multiple files | Fewer config files |
| **Routes** | Separate files | One routes.rb |
| **Validation** | FormRequest | Model validations |
| **DI Container** | Heavy use | Minimal use |
| **Queries** | Eloquent | ActiveRecord |
| **Philosophy** | Explicit | Convention over config |
| **Naming** | Singular model/table | Singular model, plural table |

---

## Next Steps

1. **Add Authentication**: Use `devise` gem or `jwt` for token-based auth
2. **Serializers**: Use `active_model_serializers` or `jsonapi-serializer` for better JSON formatting
3. **Pagination**: Use `kaminari` or `pagy` gems
4. **CORS**: Enable `rack-cors` in Gemfile and configure
5. **Testing**: Use RSpec (like PHPUnit) - `gem 'rspec-rails'`
6. **Background Jobs**: Use Sidekiq (like Laravel Queue)

---

## Helpful Resources

- **Rails Guides**: https://guides.rubyonrails.org/
- **Rails API Docs**: https://api.rubyonrails.org/
- **Ruby Docs**: https://ruby-doc.org/
- **Awesome Rails**: https://github.com/gramantin/awesome-rails

---

Happy coding! 🚀
