# This file should ensure the existence of records required to run the application in every environment (production,
# development, test). The code here should be idempotent so that it can be executed at any point in every environment.
# The data can then be loaded with the bin/rails db:seed command (or created alongside the database with db:setup).

puts "Seeding database..."

# Clear existing data
Comment.destroy_all
Post.destroy_all

# Create posts (like Laravel's factory or Symfony's fixtures)
posts = [
  {
    title: "Getting Started with Rails",
    body: "Rails is a powerful web framework that follows convention over configuration. Coming from Laravel, you'll find many similarities but with Ruby's elegance.",
    author: "John Doe",
    published: true
  },
  {
    title: "Understanding ActiveRecord",
    body: "ActiveRecord is Rails' ORM, similar to Eloquent in Laravel. It provides a powerful abstraction for database operations.",
    author: "Jane Smith",
    published: true
  },
  {
    title: "Draft: Rails vs Laravel",
    body: "This is a draft post comparing Rails and Laravel frameworks.",
    author: "Bob Johnson",
    published: false
  }
]

created_posts = posts.map do |post_data|
  Post.create!(post_data)
end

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
