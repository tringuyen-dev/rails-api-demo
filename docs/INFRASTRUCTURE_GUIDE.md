# Rails Infrastructure & Development Flow
## For Symfony & Laravel Developers

A comprehensive guide comparing Rails project infrastructure and development workflow to Symfony and Laravel.

---

## Table of Contents

- [Project Structure](#project-structure)
- [Docker Infrastructure](#docker-infrastructure)
- [Request Flow](#request-flow)
- [Development Workflow](#development-workflow)
- [Key Architectural Differences](#key-architectural-differences)
- [Command Comparison](#command-comparison)

---

## Project Structure

### Directory Comparison

```
┌─────────────────────────────────────────────────────────────────────┐
│                    Framework Structure Comparison                    │
├─────────────────────────────────────────────────────────────────────┤
│                                                                      │
│  Rails                 │  Symfony                 │  Laravel         │
│  ────────────         │  ────────────           │  ────────────    │
│  app/                 │  src/                   │  app/            │
│  ├─ controllers/      │  ├─ Controller/         │  ├─ Http/        │
│  ├─ models/           │  ├─ Entity/             │  │  ├─ Controllers/│
│  ├─ jobs/             │  ├─ Command/            │  │  ├─ Middleware/│
│  ├─ mailers/          │  ├─ Service/            │  │  └─ Requests/ │
│  ├─ forms/  (custom)  │  ├─ Form/               │  ├─ Models/      │
│  ├─ services/ (custom)│  └─ Repository/         │  ├─ Jobs/        │
│  └─ contracts/(custom)│                         │  └─ Mail/        │
│                       │                         │                  │
│  config/              │  config/                │  config/         │
│  ├─ routes.rb         │  ├─ routes.yaml         │  ├─ routes/      │
│  ├─ database.yml      │  ├─ doctrine.yaml       │  ├─ database.php │
│  └─ environments/     │  └─ packages/           │  └─ app.php      │
│                       │                         │                  │
│  db/                  │  migrations/            │  database/       │
│  ├─ migrate/          │  └─ src/Migrations/     │  ├─ migrations/  │
│  └─ seeds.rb          │                         │  └─ seeders/     │
│                       │                         │                  │
│  public/              │  public/                │  public/         │
│  ├─ (static assets)   │  ├─ index.php           │  └─ index.php    │
│  └─ (no PHP file!)    │  └─ assets/             │                  │
│                       │                         │                  │
│  Gemfile              │  composer.json          │  composer.json   │
│  Gemfile.lock         │  composer.lock          │  composer.lock   │
│                       │                         │                  │
└─────────────────────────────────────────────────────────────────────┘
```

### Current Rails Project Structure

```
rails-api-demo/
├── app/
│   ├── controllers/
│   │   ├── application_controller.rb       # Base controller (like BaseController)
│   │   └── api/v1/
│   │       ├── posts_controller.rb         # Posts CRUD
│   │       └── comments_controller.rb      # Comments CRUD
│   │
│   ├── models/
│   │   ├── application_record.rb           # Base model (like Model)
│   │   ├── post.rb                         # Post entity
│   │   └── comment.rb                      # Comment entity
│   │
│   ├── forms/                               # Like Symfony Form or Laravel FormRequest
│   │   └── post_form.rb                    # Validation & data handling
│   │
│   ├── services/                            # Business logic (same concept)
│   │   └── post_creator_service.rb         # Complex operations
│   │
│   ├── contracts/                           # Custom validators
│   │   └── post_contract.rb                # Schema validation
│   │
│   ├── jobs/                                # Background jobs (like Symfony Messenger / Laravel Jobs)
│   │   └── application_job.rb
│   │
│   └── mailers/                             # Email senders (like Symfony Mailer / Laravel Mail)
│       └── application_mailer.rb
│
├── config/
│   ├── routes.rb                            # ALL routes (not split like Laravel)
│   ├── database.yml                         # DB config (like doctrine.yaml / database.php)
│   ├── application.rb                       # App bootstrap
│   ├── environments/
│   │   ├── development.rb                   # Dev config
│   │   ├── production.rb                    # Prod config
│   │   └── test.rb                          # Test config
│   └── initializers/                        # Bootstrap code (like Symfony bundles config)
│       └── cors.rb
│
├── db/
│   ├── migrate/                             # Migrations (timestamped)
│   │   ├── 20251010071500_create_posts.rb
│   │   └── 20251010071550_create_comments.rb
│   ├── seeds.rb                             # Database seeder
│   └── schema.rb                            # Generated schema snapshot
│
├── docker-compose.yml                       # Container orchestration
├── Dockerfile.dev                           # Development image
├── Gemfile                                  # Dependencies (like composer.json)
└── Gemfile.lock                            # Lock file (like composer.lock)
```

### Key Structural Differences

| Aspect | Rails | Symfony | Laravel |
|--------|-------|---------|---------|
| **Entry Point** | No public/index file needed | public/index.php | public/index.php |
| **Routes** | One file (`routes.rb`) | YAML/annotations | Multiple files (web.php, api.php) |
| **Models** | `app/models/` | `src/Entity/` | `app/Models/` |
| **Controllers** | `app/controllers/` | `src/Controller/` | `app/Http/Controllers/` |
| **Naming** | snake_case files, PascalCase classes | PascalCase everywhere | PascalCase everywhere |
| **Autoloading** | Convention-based (automatic) | PSR-4 (configured) | PSR-4 (configured) |

---

## Docker Infrastructure

### Current Setup

```
┌──────────────────────────────────────────────────────────┐
│                  Docker Architecture                      │
├──────────────────────────────────────────────────────────┤
│                                                           │
│   ┌─────────────────┐  ┌──────────────┐  ┌───────────┐ │
│   │  rails_api_web  │  │ rails_api_db │  │rails_api_ │ │
│   │                 │  │              │  │  redis    │ │
│   │  Ruby 3.4.7     │  │ PostgreSQL   │  │ Redis 7   │ │
│   │  Rails 8.0.3    │  │ 16-alpine    │  │           │ │
│   │  Puma (server)  │  │              │  │           │ │
│   │                 │  │              │  │           │ │
│   │  Port: 3000     │  │ Port: 5432   │  │Port: 6379 │ │
│   │                 │  │              │  │           │ │
│   │  Volume: .:/rails│ │ Volume: DB   │  │Volume: DB │ │
│   │  (Hot Reload)   │  │ data         │  │ data      │ │
│   └─────────────────┘  └──────────────┘  └───────────┘ │
│                                                           │
│   Network: rails-api-demo_default                        │
│                                                           │
└──────────────────────────────────────────────────────────┘
```

### Comparison with Symfony/Laravel

#### Symfony Docker Setup (typical)

```yaml
services:
  php:
    build: .
    volumes:
      - .:/var/www/html

  nginx:
    image: nginx
    depends_on:
      - php

  postgres:
    image: postgres:16
```

**Differences:**
- Symfony needs **separate PHP + Nginx** containers
- Rails has **Puma built-in** (all-in-one)

#### Laravel Docker Setup (Sail)

```yaml
services:
  laravel.test:
    build: ./vendor/laravel/sail/runtimes/8.3
    volumes:
      - .:/var/www/html

  mysql:
    image: mysql:8.0

  redis:
    image: redis:alpine
```

**Differences:**
- Laravel Sail uses **PHP-FPM**
- Rails uses **Puma** (threaded server)
- Very similar volume mounting approach

#### Rails Docker Setup (Current)

```yaml
services:
  web:
    build:
      dockerfile: Dockerfile.dev
    volumes:
      - .:/rails              # Hot reload enabled!
      - bundle_cache:/usr/local/bundle
    command: rails server -b 0.0.0.0

  db:
    image: postgres:16-alpine

  redis:
    image: redis:7-alpine
```

**Key Points:**
- ✅ Hot reload via volume mount (same as Laravel/Symfony)
- ✅ Bundle cache for faster rebuilds
- ✅ Health checks on database
- ✅ No need for separate web server (Puma is built-in)

---

## Request Flow

### Rails Request Lifecycle

```
┌─────────────────────────────────────────────────────────────────┐
│                  HTTP Request Flow in Rails                      │
└─────────────────────────────────────────────────────────────────┘

1. HTTP Request
   ↓
   [Puma Web Server]  ← Built-in, no Nginx needed
   ↓
2. Rack Middleware Stack
   ├─ CORS middleware
   ├─ Session middleware
   ├─ Logger
   └─ ActionDispatch (Rails router)
   ↓
3. Routes (config/routes.rb)
   ↓
   namespace :api do
     namespace :v1 do
       resources :posts    ← Matches URL pattern
     end
   end
   ↓
4. Controller
   ↓
   Api::V1::PostsController#index
   ├─ before_action filters (like Symfony EventSubscriber)
   ├─ Load data from Model
   └─ Render JSON
   ↓
5. Model (ActiveRecord)
   ├─ Query database
   ├─ Associations (belongs_to, has_many)
   └─ Return data
   ↓
6. Response
   ↓
   render json: { status: 'success', data: @posts }
   ↓
7. HTTP Response
```

### Comparison with Symfony

```
Symfony Request Flow:
───────────────────────
1. Nginx/Apache
2. PHP-FPM
3. public/index.php
4. Kernel::handle()
5. EventDispatcher (RequestEvent)
6. Routing (annotations/yaml)
7. Controller
8. Service Layer
9. Doctrine ORM
10. Response
11. EventDispatcher (ResponseEvent)
```

**Key Difference:** Symfony has more explicit event system, Rails has simpler middleware stack.

### Comparison with Laravel

```
Laravel Request Flow:
─────────────────────
1. Nginx/Apache
2. PHP-FPM
3. public/index.php
4. Kernel bootstrap
5. Middleware stack
6. Router (routes/api.php)
7. Controller
8. Service/Repository
9. Eloquent ORM
10. Response
```

**Key Difference:** Laravel has more files in bootstrap, Rails is more implicit.

### Rails Specifics

#### Route → Controller Mapping

```ruby
# config/routes.rb
namespace :api do
  namespace :v1 do
    resources :posts  # Creates 7 RESTful routes
  end
end

# Generates:
# GET    /api/v1/posts          → Api::V1::PostsController#index
# POST   /api/v1/posts          → Api::V1::PostsController#create
# GET    /api/v1/posts/:id      → Api::V1::PostsController#show
# PATCH  /api/v1/posts/:id      → Api::V1::PostsController#update
# DELETE /api/v1/posts/:id      → Api::V1::PostsController#destroy
```

**Convention:** `Api::V1::PostsController` MUST be in `app/controllers/api/v1/posts_controller.rb`

This is **stricter** than Symfony/Laravel namespace conventions!

#### Controller Structure

```ruby
class Api::V1::PostsController < ApplicationController
  before_action :set_post, only: [:show, :update, :destroy]

  def index
    @posts = Post.includes(:comments).recent
    render json: { status: 'success', data: @posts }
  end

  private

  def set_post
    @post = Post.find(params[:id])
  end
end
```

**Comparison:**
- `before_action` = Symfony EventSubscriber / Laravel Middleware
- Instance variables (`@posts`) = Passed to view automatically
- No explicit dependency injection (use `include` for concerns)

---

## Development Workflow

### Daily Development Cycle

#### Starting Development

```bash
# Rails (Docker)
docker-compose up -d

# Symfony (Docker)
docker-compose up -d
symfony serve

# Laravel (Sail)
./vendor/bin/sail up -d
```

#### Editing Code

All three frameworks support **hot reload** with Docker volumes:

```yaml
# Same concept across all frameworks
volumes:
  - .:/app_directory  # Code changes reflect immediately
```

**Rails hot reload works for:**
- ✅ Controllers
- ✅ Models
- ✅ Views
- ⚠️ Config files (need server restart)
- ⚠️ Routes (need server restart)
- ⚠️ Initializers (need server restart)

### Common Development Tasks

#### 1. Adding a New Endpoint

**Rails:**
```ruby
# config/routes.rb
resources :posts do
  member do
    post :publish  # POST /posts/:id/publish
  end
end

# app/controllers/api/v1/posts_controller.rb
def publish
  @post.update(published: true)
  render json: { status: 'success' }
end
```

**Laravel:**
```php
// routes/api.php
Route::post('/posts/{post}/publish', [PostController::class, 'publish']);

// app/Http/Controllers/PostController.php
public function publish(Post $post) {
    $post->update(['published' => true]);
    return response()->json(['status' => 'success']);
}
```

**Symfony:**
```php
// src/Controller/PostController.php
#[Route('/api/posts/{id}/publish', methods: ['POST'])]
public function publish(Post $post): JsonResponse {
    $post->setPublished(true);
    $this->entityManager->flush();
    return $this->json(['status' => 'success']);
}
```

#### 2. Database Migrations

**Rails:**
```bash
# Generate migration
docker-compose run --rm web rails generate migration AddSlugToPosts slug:string

# Edit: db/migrate/20251010_add_slug_to_posts.rb
class AddSlugToPosts < ActiveRecord::Migration[8.0]
  def change
    add_column :posts, :slug, :string
    add_index :posts, :slug, unique: true
  end
end

# Run migration
docker-compose run --rm web rails db:migrate

# Rollback if needed
docker-compose run --rm web rails db:rollback
```

**Symfony:**
```bash
# Generate migration
docker-compose exec php bin/console make:migration

# Edit: migrations/VersionXXXX.php

# Run migration
docker-compose exec php bin/console doctrine:migrations:migrate
```

**Laravel:**
```bash
# Generate migration
sail artisan make:migration add_slug_to_posts

# Edit: database/migrations/xxxx_add_slug_to_posts.php

# Run migration
sail artisan migrate

# Rollback
sail artisan migrate:rollback
```

**Key Difference:** Rails migrations are **reversible by default** (can auto-rollback simple changes).

#### 3. Adding New Dependencies

**Rails:**
```bash
# Edit Gemfile
gem 'sidekiq'  # Background jobs

# Install
docker-compose run --rm web bundle install

# Restart (to load new gem)
docker-compose restart web
```

**Symfony:**
```bash
docker-compose exec php composer require symfony/mailer
# Auto-configures via Flex
```

**Laravel:**
```bash
sail composer require laravel/horizon
sail artisan vendor:publish
```

#### 4. Running Console/REPL

**Rails:**
```bash
docker-compose run --rm web rails console

# Inside console (IRB):
post = Post.first
post.title = "Updated"
post.save
Post.where(published: true).count
```

**Symfony:**
```bash
docker-compose exec php bin/console debug:container
docker-compose exec php psql  # For database
```

**Laravel:**
```bash
sail artisan tinker

# Inside tinker:
$post = Post::first();
$post->title = "Updated";
$post->save();
Post::where('published', true)->count();
```

**Similarity:** Rails console = Laravel Tinker (interactive REPL for model manipulation)

#### 5. Testing

**Rails (with RSpec):**
```bash
# Add to Gemfile
gem 'rspec-rails', group: [:development, :test]

# Setup
docker-compose run --rm web rails generate rspec:install

# Run tests
docker-compose run --rm web rspec

# Run specific file
docker-compose run --rm web rspec spec/models/post_spec.rb
```

**Symfony (PHPUnit):**
```bash
docker-compose exec php bin/phpunit
docker-compose exec php bin/phpunit tests/Unit/PostTest.php
```

**Laravel (PHPUnit):**
```bash
sail test
sail test --filter PostTest
```

---

## Key Architectural Differences

### 1. Convention over Configuration

**Rails Philosophy:**
```
Class Name: Post
  ↓
File: app/models/post.rb
  ↓
Table: posts (automatically pluralized)
  ↓
Foreign Key: post_id (automatically named)
```

**Symfony/Laravel:**
- More explicit configuration required
- Doctrine annotations or config files
- Can name tables/columns however you want

### 2. Autoloading

**Rails:**
```ruby
# No require statements needed!
class PostsController < ApplicationController
  def index
    @posts = Post.all  # Post class auto-loaded
  end
end
```

**Mechanism:** Rails scans `app/` directory and autoloads classes based on file paths.

**Symfony/Laravel:**
- PSR-4 autoloading via composer
- Explicit `use` statements required

```php
use App\Entity\Post;  // Explicit import
```

### 3. Model Associations

**Rails (ActiveRecord):**
```ruby
class Post < ApplicationRecord
  has_many :comments, dependent: :destroy
  belongs_to :user
end

# Usage:
post.comments  # Automatically queries comments table
post.user      # Automatically queries users table
```

**Symfony (Doctrine):**
```php
#[ORM\OneToMany(targetEntity: Comment::class, mappedBy: 'post')]
private Collection $comments;

#[ORM\ManyToOne(targetEntity: User::class)]
private User $user;

// Usage:
$post->getComments();
$post->getUser();
```

**Laravel (Eloquent):**
```php
class Post extends Model {
    public function comments() {
        return $this->hasMany(Comment::class);
    }

    public function user() {
        return $this->belongsTo(User::class);
    }
}

// Usage:
$post->comments;
$post->user;
```

**Similarity:** Rails ActiveRecord and Laravel Eloquent are very similar (both Active Record pattern).

**Difference:** Symfony uses Data Mapper pattern (more complex but more flexible).

### 4. Migrations Approach

**Rails:**
- Migration files are **timestamped** (`20251010071500_create_posts.rb`)
- Reversible by default
- Schema tracked in `db/schema.rb`

**Symfony:**
- Uses Doctrine migrations
- Version-based
- Schema recreated from entities

**Laravel:**
- Similar to Rails (timestamped)
- Not always reversible
- Schema tracked via migrations

### 5. Environment Configuration

**Rails:**
```ruby
# config/environments/development.rb
Rails.application.configure do
  config.cache_classes = false
  config.eager_load = false
end
```

**Symfony:**
```yaml
# config/packages/dev/framework.yaml
framework:
    cache: false
```

**Laravel:**
```php
// config/app.php with .env
'debug' => env('APP_DEBUG', false),
```

**Key Difference:** Rails has **separate files per environment**, Symfony uses packages per environment, Laravel uses single files with `.env` variables.

---

## Command Comparison

### Framework Commands Side-by-Side

| Task | Rails | Symfony | Laravel |
|------|-------|---------|---------|
| **Start Server** | `rails server` | `symfony serve` | `php artisan serve` |
| **Console/REPL** | `rails console` | `bin/console` | `artisan tinker` |
| **List Routes** | `rails routes` | `bin/console debug:router` | `artisan route:list` |
| **Generate Model** | `rails g model Post` | `bin/console make:entity Post` | `artisan make:model Post` |
| **Generate Controller** | `rails g controller Posts` | `bin/console make:controller PostController` | `artisan make:controller PostController` |
| **Create Migration** | `rails g migration AddSlug` | `bin/console make:migration` | `artisan make:migration` |
| **Run Migrations** | `rails db:migrate` | `bin/console doctrine:migrations:migrate` | `artisan migrate` |
| **Rollback Migration** | `rails db:rollback` | `bin/console doctrine:migrations:migrate prev` | `artisan migrate:rollback` |
| **Seed Database** | `rails db:seed` | Custom command | `artisan db:seed` |
| **Clear Cache** | `rails tmp:cache:clear` | `bin/console cache:clear` | `artisan cache:clear` |
| **Run Tests** | `rspec` / `rails test` | `bin/phpunit` | `artisan test` |

### Docker Commands

| Task | Rails | Symfony | Laravel |
|------|-------|---------|---------|
| **Start** | `docker-compose up -d` | `docker-compose up -d` | `sail up -d` |
| **Stop** | `docker-compose down` | `docker-compose down` | `sail down` |
| **Run Command** | `docker-compose run --rm web rails ...` | `docker-compose exec php bin/console ...` | `sail artisan ...` |
| **Access Shell** | `docker-compose exec web bash` | `docker-compose exec php bash` | `sail shell` |
| **View Logs** | `docker-compose logs -f web` | `docker-compose logs -f php` | `sail logs -f` |
| **Install Deps** | `docker-compose run --rm web bundle install` | `docker-compose exec php composer install` | `sail composer install` |

---

## Summary: Rails vs Symfony vs Laravel

### Philosophy

| Framework | Philosophy | Best For |
|-----------|-----------|----------|
| **Rails** | Convention over Configuration | Rapid development, startups |
| **Symfony** | Explicit Configuration | Enterprise, complex apps |
| **Laravel** | Developer Happiness | Modern PHP apps, APIs |

### Learning Curve (for you)

Coming from **Symfony + Laravel**, you'll find:

**Easy to grasp:**
- ✅ MVC pattern
- ✅ ORM concepts (ActiveRecord ≈ Eloquent)
- ✅ Migrations
- ✅ RESTful routing
- ✅ Docker setup

**Need to learn:**
- ⚠️ Ruby syntax and idioms
- ⚠️ Convention-based autoloading
- ⚠️ Rails "magic" (less explicit than Symfony)
- ⚠️ Different ecosystem (gems vs packages)

### Development Speed

```
Quick prototype:  Rails ≥ Laravel > Symfony
Complex app:      Symfony ≥ Rails > Laravel
Team size:        All scale well
Maintenance:      Symfony > Rails > Laravel (in large teams)
```

### When to Choose What

**Choose Rails when:**
- Building MVPs quickly
- Team values conventions
- Need mature ecosystem
- Building SaaS products

**Choose Symfony when:**
- Enterprise requirements
- Need explicit control
- Complex business logic
- Multiple applications sharing code

**Choose Laravel when:**
- Modern PHP stack
- Great documentation needed
- Rapid API development
- Familiar with PHP ecosystem

---

## Quick Reference Card

### Your Current Rails Project

**Running:** http://localhost:3000

**Structure:**
- Controllers: `app/controllers/api/v1/`
- Models: `app/models/`
- Routes: `config/routes.rb`
- Migrations: `db/migrate/`

**Common Commands:**
```bash
# Start
docker-compose up -d

# Console
docker-compose run --rm web rails console

# Migrate
docker-compose run --rm web rails db:migrate

# Routes
docker-compose run --rm web rails routes

# Test
curl http://localhost:3000/api/v1/posts
```

**Happy Rails development!** 🚀
