# Rails API Demo

A comprehensive Rails 8 API-only application demonstrating modern authentication patterns, validation strategies, and infrastructure best practices.

## Features

- **JWT Authentication**: Token-based authentication for secure API access
- **Form Objects Pattern**: Clean validation and business logic separation using dry-validation
- **JSON:API Serialization**: Standardized API responses
- **Docker Support**: Full containerization with Docker Compose
- **PostgreSQL Database**: Production-ready database setup
- **Modern Rails 8**: Built with the latest Rails features (Solid Cache, Solid Queue, Solid Cable)

## Tech Stack

- **Ruby**: 3.3+
- **Rails**: 8.0.3
- **Database**: PostgreSQL 16
- **Authentication**: JWT with bcrypt
- **Serialization**: jsonapi-serializer
- **Validation**: dry-validation
- **Deployment**: Kamal-ready, Docker-optimized

## Quick Start

### Prerequisites

- Docker and Docker Compose (recommended)
- Ruby 3.3+ (for local development)
- PostgreSQL 16+ (for local development)

### Docker Setup (Recommended)

```bash
# Build and start containers
docker-compose up --build

# Run migrations
docker-compose exec web rails db:create db:migrate

# Run console
docker-compose exec web rails console
```

See [DOCKER_SETUP.md](docs/DOCKER_SETUP.md) for detailed Docker configuration.

### Local Development

```bash
# Install dependencies
bundle install

# Setup database
rails db:create db:migrate

# Start server
rails server
```

## Authentication & Authorization

This project implements JWT authentication with Role-Based Access Control (RBAC):

**Authentication:**
- User registration (signup)
- User login with JWT token generation
- Protected routes using JWT authentication
- Secure password handling with bcrypt

**Authorization (RBAC):**
- 4 role levels: guest, user, moderator, admin
- Role-based endpoint protection
- Resource ownership checks
- Hierarchical permission system

**Guides**:
- [QUICK_START_AUTH.md](docs/QUICK_START_AUTH.md) - Quick authentication testing
- [JWT_AUTHENTICATION_GUIDE.md](docs/JWT_AUTHENTICATION_GUIDE.md) - JWT implementation details
- [RBAC_GUIDE.md](docs/RBAC_GUIDE.md) - Complete RBAC guide with examples

## API Documentation

### Core Endpoints

**Authentication:**
- `POST /api/v1/auth/signup` - Create new user account
- `POST /api/v1/auth/login` - Login and receive JWT token
- `GET /api/v1/auth/me` - Get current authenticated user info (requires token)

**Admin (RBAC - requires admin role):**
- `GET /api/v1/admin/users` - List all users
- `GET /api/v1/admin/users/:id` - Show user details
- `PATCH /api/v1/admin/users/:id` - Update user (including role)
- `DELETE /api/v1/admin/users/:id` - Delete user

**Posts (RBAC - moderators can edit any post):**
- `GET /api/v1/posts` - List all posts (public)
- `POST /api/v1/posts` - Create post (authenticated users)
- `PATCH /api/v1/posts/:id` - Update post (owner or moderator)
- `DELETE /api/v1/posts/:id` - Delete post (owner or moderator)

Full API documentation available:
- [API_DOCUMENTATION.md](docs/API_DOCUMENTATION.md) - Complete endpoint reference
- [API_GUIDE.md](docs/API_GUIDE.md) - API usage patterns
- [POSTMAN_COLLECTION.json](POSTMAN_COLLECTION.json) - Import into Postman for testing

## Architecture & Patterns

### Exception Handling

This project uses centralized exception handling for clean, consistent error responses:

- Authorization methods raise exceptions (not render JSON)
- ExceptionHandler concern catches and formats all errors
- Custom error classes for different error types (InsufficientRoleError, NotOwnerError, etc.)
- Catch-all handler for unexpected errors (production only)
- Follows Laravel's exception handler pattern

**Guide**:
- [ERROR_HANDLING_COMPLETE_GUIDE.md](docs/ERROR_HANDLING_COMPLETE_GUIDE.md) - Development vs production handling

### Form Objects

This project demonstrates a Laravel-like Form Request pattern in Rails using dry-validation:

- [VALIDATION_PATTERNS.md](docs/VALIDATION_PATTERNS.md) - Comprehensive validation strategies
- [LARAVEL_VS_RAILS_VALIDATION.md](docs/LARAVEL_VS_RAILS_VALIDATION.md) - Laravel comparison
- [TEST_FORM_OBJECT.md](docs/TEST_FORM_OBJECT.md) - Form object testing examples

### Infrastructure

- [INFRASTRUCTURE_GUIDE.md](docs/INFRASTRUCTURE_GUIDE.md) - Complete infrastructure setup and deployment guide

### Console Examples

- [RAILS_CONSOLE_EXAMPLES.md](docs/RAILS_CONSOLE_EXAMPLES.md) - Useful Rails console commands for testing

## Project Structure

```
app/
├── controllers/
│   └── api/v1/
│       └── auth_controller.rb       # Authentication endpoints
├── forms/
│   └── auth/                        # Form objects for validation
│       ├── login_form.rb
│       ├── register_form.rb
│       └── refresh_token_form.rb
├── models/
│   ├── user.rb                      # User model with authentication
│   ├── post.rb                      # Post model
│   └── comment.rb                   # Comment model
├── serializers/                     # JSON:API serializers
└── services/                        # Business logic services

config/
├── routes.rb                        # API routes
├── database.yml                     # Database configuration
└── initializers/                    # App configuration

db/
├── migrate/                         # Database migrations
└── schema.rb                        # Current database schema
```

## Development

### Running Tests

```bash
# Run all tests
rails test

# Run specific test
rails test test/controllers/api/v1/auth_controller_test.rb
```

### Code Quality

```bash
# Run Rubocop
rubocop

# Run Brakeman security scan
brakeman
```

### Database Console

```bash
# Rails console
rails console

# Database console
rails dbconsole
```

## Deployment

This application is configured for deployment with:

- **Kamal**: For zero-downtime Docker deployments
- **Docker**: Production-optimized Dockerfile included
- **Environment Variables**: Secure configuration management

See [INFRASTRUCTURE_GUIDE.md](docs/INFRASTRUCTURE_GUIDE.md) for deployment instructions.

## Configuration

This project uses a hybrid approach for managing secrets:
- **Local Development**: `.env` file for easy configuration
- **Production**: Rails encrypted credentials for security

### Local Development Setup

1. Copy the environment template:
```bash
cp .env.example .env
```

2. Edit `.env` with your local settings (database, JWT key, etc.)

3. The `.env` file is gitignored and safe for local development

### Production Configuration

Production secrets are stored in Rails encrypted credentials:

```bash
# Edit production credentials
EDITOR="code --wait" rails credentials:edit --environment production
```

Add production secrets:
```yaml
jwt:
  secret_key: <your_production_jwt_key>

database:
  password: <your_production_db_password>
```

**Deployment:**
Set `RAILS_MASTER_KEY` environment variable on your server with the value from `config/master.key`

### Security Notes

```
┌─────────────────────────────────────────────────────────┐
│ File                    │ Commit to Git? │ Environment  │
├─────────────────────────────────────────────────────────┤
│ .env                    │ ❌ NO          │ Development  │
│ .env.example            │ ✅ YES         │ Template     │
│ credentials.yml.enc     │ ✅ YES         │ Production   │
│ master.key              │ ❌ NO          │ Production   │
└─────────────────────────────────────────────────────────┘
```

## Contributing

This is a learning/demo project. Feel free to fork and experiment!

## License

This project is available as open source under the terms of the MIT License.

## Resources

- [Rails Guides](https://guides.rubyonrails.org/)
- [JWT.io](https://jwt.io/)
- [dry-validation](https://dry-rb.org/gems/dry-validation/)
- [JSON:API Specification](https://jsonapi.org/)
