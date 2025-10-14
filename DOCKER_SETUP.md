# Docker Setup Guide for Rails API

## 🐳 Running Rails with Docker (Like Laravel Sail)

Your Rails application is now configured to run in Docker containers, similar to Laravel Sail or Docker Compose setup you're familiar with.

---

## Quick Start

```bash
# Build and start containers
docker-compose up --build

# Or run in background
docker-compose up -d

# Stop containers
docker-compose down

# View logs
docker-compose logs -f web
```

---

## Architecture

```
┌──────────────────────────────────────────────────────┐
│                    Docker Compose                     │
├──────────────────────────────────────────────────────┤
│                                                       │
│  ┌─────────────────┐  ┌──────────────┐  ┌─────────┐│
│  │  Web Container  │  │ PostgreSQL   │  │  Redis  ││
│  │  (Rails/Puma)   │  │  Container   │  │Container││
│  │  Port: 3000     │  │  Port: 5432  │  │Port:6379││
│  └─────────────────┘  └──────────────┘  └─────────┘│
│                                                       │
└──────────────────────────────────────────────────────┘
```

Similar to Laravel:
- **Web** = Laravel app container (PHP-FPM)
- **PostgreSQL** = MySQL container
- **Redis** = Redis container (for caching, jobs)

---

## Container Details

### 1. Web Container (Rails Application)
- **Image**: Ruby 3.4.7
- **Port**: 3000 → localhost:3000
- **Volume**: `.` mounted to `/rails` (hot reload enabled)
- **Command**: `rails server -b 0.0.0.0`

### 2. Database Container (PostgreSQL)
- **Image**: PostgreSQL 16
- **Port**: 5432 → localhost:5432
- **Credentials**:
  - User: `postgres`
  - Password: `password`
  - Database: `rails_api_demo_development`
- **Volume**: Persistent data in `postgres_data`

### 3. Redis Container (Optional)
- **Image**: Redis 7
- **Port**: 6379 → localhost:6379
- **Volume**: Persistent data in `redis_data`

---

## Setup Steps

### Step 1: Build Images

```bash
docker-compose build
```

This installs:
- Ruby 3.4.7
- PostgreSQL client
- Build tools
- All Ruby gems from Gemfile

### Step 2: Create Database

```bash
docker-compose run --rm web rails db:create
docker-compose run --rm web rails db:migrate
docker-compose run --rm web rails db:seed
```

### Step 3: Start Containers

```bash
docker-compose up
```

Access your API at: **http://localhost:3000**

---

## Common Commands

### Docker Compose Commands

```bash
# Start all containers
docker-compose up

# Start in background (detached mode)
docker-compose up -d

# Stop all containers
docker-compose down

# Stop and remove volumes (⚠️ deletes database!)
docker-compose down -v

# View logs
docker-compose logs
docker-compose logs -f web     # Follow web container logs
docker-compose logs -f db      # Follow database logs

# Restart containers
docker-compose restart

# Rebuild images (after Gemfile changes)
docker-compose build
docker-compose up --build
```

### Rails Commands in Docker

```bash
# Run rails console
docker-compose run --rm web rails console

# Run migrations
docker-compose run --rm web rails db:migrate

# Run seeds
docker-compose run --rm web rails db:seed

# Reset database
docker-compose run --rm web rails db:reset

# Generate model
docker-compose run --rm web rails generate model User name:string email:string

# Install new gems (after updating Gemfile)
docker-compose run --rm web bundle install
docker-compose restart web
```

### Execute Commands in Running Container

```bash
# Access bash shell in web container
docker-compose exec web bash

# Once inside container:
rails console
rails db:migrate
bundle install
```

### Database Commands

```bash
# Connect to PostgreSQL
docker-compose exec db psql -U postgres -d rails_api_demo_development

# Backup database
docker-compose exec db pg_dump -U postgres rails_api_demo_development > backup.sql

# Restore database
docker-compose exec -T db psql -U postgres rails_api_demo_development < backup.sql
```

---

## File Structure

```
rails-api-demo/
├── docker-compose.yml          # Container orchestration (like docker-compose.yml)
├── Dockerfile.dev              # Development Dockerfile
├── Dockerfile                  # Production Dockerfile (Kamal deployment)
├── .dockerignore               # Files to exclude from image
├── config/
│   └── database.yml            # Database config (reads ENV vars)
└── Gemfile                     # Ruby dependencies (like composer.json)
```

---

## Environment Variables

Docker sets these automatically (defined in docker-compose.yml):

```yaml
DATABASE_HOST: db
DATABASE_USERNAME: postgres
DATABASE_PASSWORD: password
DATABASE_NAME: rails_api_demo_development
RAILS_ENV: development
```

You can override these in `docker-compose.yml` or create a `.env` file.

---

## Volume Mounts

### Application Code (Hot Reload)
```yaml
volumes:
  - .:/rails  # Your code is mounted, changes reflect immediately!
```

Like Laravel Sail, you can edit files on your Mac and see changes instantly without rebuilding.

### Bundle Cache (Faster Builds)
```yaml
volumes:
  - bundle_cache:/usr/local/bundle  # Gems persist between builds
```

### Database Data (Persistent)
```yaml
volumes:
  - postgres_data:/var/lib/postgresql/data  # Database persists
```

---

## Comparison: Laravel vs Rails

| Laravel (Sail) | Rails (Docker Compose) |
|----------------|------------------------|
| `sail up` | `docker-compose up` |
| `sail artisan` | `docker-compose run web rails` |
| `sail composer install` | `docker-compose run web bundle install` |
| `sail mysql` | `docker-compose exec db psql -U postgres` |
| `sail shell` | `docker-compose exec web bash` |
| `.env` DATABASE_URL | docker-compose.yml environment |

---

## Troubleshooting

### Port Already in Use

If you get "port 3000 already in use":

```bash
# Stop native Rails server first
# Find process
lsof -ti:3000 | xargs kill -9

# Or use different port in docker-compose.yml
ports:
  - "3001:3000"  # Access via localhost:3001
```

### Database Connection Failed

```bash
# Check if database container is running
docker-compose ps

# Check database logs
docker-compose logs db

# Recreate database
docker-compose run --rm web rails db:drop db:create db:migrate db:seed
```

### Gem Installation Failed

```bash
# Rebuild without cache
docker-compose build --no-cache

# Remove volumes and start fresh
docker-compose down -v
docker-compose up --build
```

### Permission Issues

```bash
# Fix file permissions
sudo chown -R $USER:$USER .

# Or run with correct user (add to docker-compose.yml)
user: "${UID}:${GID}"
```

---

## Migration from Native Setup

### 1. Export SQLite Data

```bash
# On native setup
rails runner "
  Post.all.each do |post|
    puts post.to_json
  end
" > posts.json
```

### 2. Start Docker Setup

```bash
docker-compose up -d
docker-compose run --rm web rails db:create db:migrate
```

### 3. Import Data

```bash
docker-compose run --rm web rails console
# Then in console:
# Copy your seed data or import JSON
```

---

## Development Workflow

### Daily Workflow

```bash
# Morning: Start containers
docker-compose up -d

# Work on your code (changes auto-reload!)
# Edit files in VS Code, Vim, etc.

# Run migrations when needed
docker-compose run --rm web rails db:migrate

# Evening: Stop containers
docker-compose down
```

### Adding New Gems

```bash
# 1. Edit Gemfile on your Mac
# 2. Install gem
docker-compose run --rm web bundle install

# 3. Restart web container
docker-compose restart web
```

### Running Tests

```bash
# Install RSpec (add to Gemfile)
gem 'rspec-rails', '~> 6.0', group: [:development, :test]

# Setup
docker-compose run --rm web bundle install
docker-compose run --rm web rails generate rspec:install

# Run tests
docker-compose run --rm web rspec
```

---

## Performance Tips

### 1. Use Docker Volumes for Gems
Already configured in docker-compose.yml:
```yaml
volumes:
  - bundle_cache:/usr/local/bundle
```

### 2. Use Docker BuildKit
```bash
export DOCKER_BUILDKIT=1
docker-compose build
```

### 3. Limit Logging
Add to docker-compose.yml:
```yaml
logging:
  driver: "json-file"
  options:
    max-size: "10m"
    max-file: "3"
```

---

## Production Deployment

For production, use the main `Dockerfile` with Kamal:

```bash
# Production deployment
kamal setup
kamal deploy
```

See [Kamal documentation](https://kamal-deploy.org/) for details.

---

## Useful Docker Commands

```bash
# View all containers
docker ps

# View all images
docker images

# Clean up unused resources
docker system prune

# View volume usage
docker volume ls

# Remove specific volume
docker volume rm rails-api-demo_postgres_data

# View container resource usage
docker stats
```

---

## Summary

### To Start Development

```bash
# One-time setup
docker-compose build
docker-compose run --rm web rails db:create db:migrate db:seed

# Daily usage
docker-compose up -d

# Access your API
curl http://localhost:3000/api/v1/posts
```

### To Stop

```bash
docker-compose down
```

---

## Next Steps

1. ✅ Add more API endpoints
2. ✅ Install additional gems (redis, sidekiq, etc.)
3. ✅ Set up ActionCable for WebSockets
4. ✅ Add RSpec for testing
5. ✅ Configure CORS for frontend
6. ✅ Deploy to production with Kamal

Happy Docker-ized Rails development! 🐳🚀
