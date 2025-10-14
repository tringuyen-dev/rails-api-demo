#!/bin/bash

# Rails API Docker Setup Script
# Makes it easy to setup and run Rails in Docker (like Laravel Sail)

set -e

echo "🐳 Rails Docker Setup"
echo "====================="
echo ""

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Check if Docker is running
if ! docker info > /dev/null 2>&1; then
  echo -e "${RED}❌ Docker is not running. Please start Docker Desktop and try again.${NC}"
  exit 1
fi

echo -e "${GREEN}✅ Docker is running${NC}"
echo ""

# Build images
echo "📦 Building Docker images (this may take a few minutes)..."
docker-compose build

echo ""
echo -e "${GREEN}✅ Images built successfully${NC}"
echo ""

# Start containers
echo "🚀 Starting containers..."
docker-compose up -d

echo ""
echo -e "${GREEN}✅ Containers started${NC}"
echo ""

# Wait for database to be ready
echo "⏳ Waiting for PostgreSQL to be ready..."
sleep 5

# Create database
echo "🗄️  Creating database..."
docker-compose run --rm web rails db:create

echo ""
echo "🔄 Running migrations..."
docker-compose run --rm web rails db:migrate

echo ""
echo "🌱 Seeding database..."
docker-compose run --rm web rails db:seed

echo ""
echo -e "${GREEN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo -e "${GREEN}✅ Setup complete!${NC}"
echo -e "${GREEN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo ""
echo "Your Rails API is now running at:"
echo -e "${YELLOW}  http://localhost:3000${NC}"
echo ""
echo "Test it with:"
echo -e "${YELLOW}  curl http://localhost:3000/api/v1/posts${NC}"
echo ""
echo "Useful commands:"
echo "  docker-compose logs -f web    # View logs"
echo "  docker-compose exec web bash  # Access container shell"
echo "  docker-compose down           # Stop containers"
echo ""
echo -e "${GREEN}Happy coding! 🚀${NC}"
