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

See [DOCKER_SETUP.md](DOCKER_SETUP.md) for detailed Docker configuration.

### Local Development

```bash
# Install dependencies
bundle install

# Setup database
rails db:create db:migrate

# Start server
rails server
```

## Authentication

This project implements JWT authentication with:

- User registration (signup)
- User login with JWT token generation
- Protected routes using JWT authentication
- Secure password handling with bcrypt

**Note**: Refresh token functionality is documented but not yet fully implemented. See documentation files for planned architecture.

**Guides**:
- [QUICK_START_AUTH.md](QUICK_START_AUTH.md) - Quick authentication testing
- [JWT_AUTHENTICATION_GUIDE.md](JWT_AUTHENTICATION_GUIDE.md) - Planned implementation details

## API Documentation

### Core Endpoints

**Implemented:**
- `POST /api/v1/auth/signup` - Create new user account
- `POST /api/v1/auth/login` - Login and receive JWT token
- `GET /api/v1/auth/me` - Get current authenticated user info (requires token)

**Planned (see documentation):**
- `POST /api/v1/auth/refresh` - Refresh access token
- `POST /api/v1/auth/logout` - Logout and invalidate tokens

Full API documentation available:
- [API_DOCUMENTATION.md](API_DOCUMENTATION.md) - Complete endpoint reference
- [API_GUIDE.md](API_GUIDE.md) - API usage patterns
- [POSTMAN_COLLECTION.json](POSTMAN_COLLECTION.json) - Import into Postman for testing

## Architecture & Patterns

### Form Objects

This project demonstrates a Laravel-like Form Request pattern in Rails using dry-validation:

- [VALIDATION_PATTERNS.md](VALIDATION_PATTERNS.md) - Comprehensive validation strategies
- [LARAVEL_VS_RAILS_VALIDATION.md](LARAVEL_VS_RAILS_VALIDATION.md) - Laravel comparison
- [TEST_FORM_OBJECT.md](TEST_FORM_OBJECT.md) - Form object testing examples

### Infrastructure

- [INFRASTRUCTURE_GUIDE.md](INFRASTRUCTURE_GUIDE.md) - Complete infrastructure setup and deployment guide

### Console Examples

- [RAILS_CONSOLE_EXAMPLES.md](RAILS_CONSOLE_EXAMPLES.md) - Useful Rails console commands for testing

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

See [INFRASTRUCTURE_GUIDE.md](INFRASTRUCTURE_GUIDE.md) for deployment instructions.

## Environment Variables

Create a `.env` file (not tracked in git):

```env
DATABASE_URL=postgresql://user:password@localhost/rails_api_demo
SECRET_KEY_BASE=your_secret_key_here
RAILS_ENV=development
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
