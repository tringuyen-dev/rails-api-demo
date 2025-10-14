# This file should ensure the existence of records required to run the application in every environment (production,
# development, test). The code here should be idempotent so that it can be executed at any point in every environment.
# The data can then be loaded with the bin/rails db:seed command (or created alongside the database with db:setup).

puts "Seeding database..."

# Clear existing data
Comment.destroy_all
Post.destroy_all
User.destroy_all

# Create users with different roles (for RBAC testing)
puts "Creating users with different roles..."

admin = User.create!(
  name: "Admin User",
  email: "admin@example.com",
  password: "password123",
  password_confirmation: "password123",
  role: :admin
)

moderator = User.create!(
  name: "Moderator User",
  email: "moderator@example.com",
  password: "password123",
  password_confirmation: "password123",
  role: :moderator
)

user1 = User.create!(
  name: "John Doe",
  email: "john@example.com",
  password: "password123",
  password_confirmation: "password123",
  role: :user
)

user2 = User.create!(
  name: "Jane Smith",
  email: "jane@example.com",
  password: "password123",
  password_confirmation: "password123",
  role: :user
)

puts "Created #{User.count} users:"
puts "  - Admin: admin@example.com (password: password123)"
puts "  - Moderator: moderator@example.com (password: password123)"
puts "  - User: john@example.com (password: password123)"
puts "  - User: jane@example.com (password: password123)"

# Create posts (like Laravel's factory or Symfony's fixtures)
# Associate posts with users
puts "Creating posts..."

post1 = user1.posts.create!(
  title: "Getting Started with Rails",
  body: "Rails is a powerful web framework that follows convention over configuration. Coming from Laravel, you'll find many similarities but with Ruby's elegance.",
  published: true
)

post2 = user2.posts.create!(
  title: "Understanding ActiveRecord",
  body: "ActiveRecord is Rails' ORM, similar to Eloquent in Laravel. It provides a powerful abstraction for database operations.",
  published: true
)

post3 = user1.posts.create!(
  title: "Draft: Rails vs Laravel",
  body: "This is a draft post comparing Rails and Laravel frameworks.",
  published: false
)

post4 = moderator.posts.create!(
  title: "Moderator Post",
  body: "This post was created by a moderator to test RBAC permissions.",
  published: true
)

created_posts = [ post1, post2, post3, post4 ]
puts "Created #{created_posts.count} posts"

# Create comments for posts
comments_data = [
  { post: created_posts[0], body: "Great introduction!", author: "Alice" },
  { post: created_posts[0], body: "Very helpful for beginners", author: "Charlie" },
  { post: created_posts[1], body: "I love ActiveRecord!", author: "David" }
]

comments_data.each do |comment_data|
  Comment.create!(comment_data)
end

puts "Created #{Comment.count} comments"
puts "Seeding completed!"
