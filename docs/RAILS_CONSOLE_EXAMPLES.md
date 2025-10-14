# Rails Console Examples (Like Laravel Tinker)

## Starting the Console

```bash
rails console
# or shorthand:
rails c
```

---

## Basic CRUD Operations

### Create Records

```ruby
# Method 1: Create and save in one step
post = Post.create(
  title: "My First Post",
  body: "This is the content",
  author: "John Doe",
  published: true
)

# Method 2: New + Save (allows validations to run before save)
post = Post.new(
  title: "Another Post",
  body: "More content",
  author: "Jane Smith",
  published: false
)
post.save  # Returns true/false

# Check for errors if save fails
post.errors.full_messages
```

### Read Records

```ruby
# Get all
posts = Post.all
posts.count

# Find by ID (raises exception if not found)
post = Post.find(1)

# Find by (returns nil if not found)
post = Post.find_by(id: 1)
post = Post.find_by(title: "My First Post")

# Find multiple
posts = Post.where(published: true)
posts = Post.where("created_at > ?", 1.week.ago)

# Get first/last
post = Post.first
post = Post.last

# Order
posts = Post.order(created_at: :desc)
posts = Post.order(title: :asc)

# Limit
posts = Post.limit(5)

# Chain queries
posts = Post.where(published: true).order(created_at: :desc).limit(10)
```

### Update Records

```ruby
# Method 1: Update attributes directly
post = Post.find(1)
post.update(title: "Updated Title")

# Method 2: Set and save
post = Post.find(1)
post.title = "New Title"
post.body = "New content"
post.save

# Update all
Post.where(published: false).update_all(published: true)
```

### Delete Records

```ruby
# Delete single record
post = Post.find(1)
post.destroy

# Delete by condition
Post.where(published: false).destroy_all

# Delete all
Post.destroy_all  # Runs callbacks
Post.delete_all   # Faster, no callbacks
```

---

## Associations

### Working with has_many / belongs_to

```ruby
# Get post's comments
post = Post.find(1)
comments = post.comments

# Create comment for a post
post = Post.find(1)
comment = post.comments.create(
  body: "Great post!",
  author: "Alice"
)

# Or using build + save
comment = post.comments.build(body: "Another comment", author: "Bob")
comment.save

# Access parent from child
comment = Comment.find(1)
post = comment.post

# Count associations
post.comments.count

# Filter associations
post.comments.where(author: "Alice")
```

### Eager Loading (Avoid N+1 Queries)

```ruby
# Bad: N+1 query problem
posts = Post.all
posts.each do |post|
  puts post.comments.count  # Executes query for each post
end

# Good: Eager load
posts = Post.includes(:comments)
posts.each do |post|
  puts post.comments.count  # Uses preloaded data
end
```

---

## Scopes

```ruby
# Use scopes defined in model
Post.published
Post.recent
Post.published.recent

# Define scope in console (temporary)
Post.scope :draft, -> { where(published: false) }
Post.draft
```

---

## Validations

```ruby
# Check if valid
post = Post.new(title: "")
post.valid?  # Returns false

# Get validation errors
post.errors.full_messages  # ["Title can't be blank", ...]

# Save without validation (not recommended)
post.save(validate: false)
```

---

## Queries (Advanced)

### Where Conditions

```ruby
# Simple conditions
Post.where(published: true)
Post.where(author: "John Doe")

# Multiple conditions (AND)
Post.where(published: true, author: "John Doe")

# OR conditions
Post.where(author: "John Doe").or(Post.where(author: "Jane Smith"))

# NOT conditions
Post.where.not(published: false)

# Comparison
Post.where("created_at > ?", 1.week.ago)
Post.where("id >= ?", 10)

# LIKE queries
Post.where("title LIKE ?", "%Rails%")

# IN queries
Post.where(id: [1, 2, 3])
Post.where(author: ["John Doe", "Jane Smith"])
```

### Aggregations

```ruby
# Count
Post.count
Post.where(published: true).count

# Average, Sum, Minimum, Maximum
Post.average(:id)
Post.sum(:id)
Post.minimum(:id)
Post.maximum(:id)

# Group by
Post.group(:author).count
# => {"John Doe" => 5, "Jane Smith" => 3}
```

### Joins

```ruby
# Inner join
Post.joins(:comments)

# Left join
Post.left_joins(:comments)

# Conditions on joined table
Post.joins(:comments).where(comments: { author: "Alice" })
```

### Select

```ruby
# Select specific columns
Post.select(:id, :title)

# Calculations
Post.select("COUNT(*) as count, author").group(:author)
```

---

## Database Inspection

```ruby
# Show table columns
Post.column_names
# => ["id", "title", "body", "author", "published", "created_at", "updated_at"]

# Check table name
Post.table_name
# => "posts"

# Get SQL for a query
Post.where(published: true).to_sql
```

---

## Useful Methods

### Inspect Objects

```ruby
# Pretty print
post = Post.first
pp post

# As JSON
post.as_json
post.as_json(include: :comments)

# Attributes hash
post.attributes
# => {"id"=>1, "title"=>"...", "body"=>"...", ...}
```

### Reload

```ruby
post = Post.find(1)
post.title = "Changed"

# Discard changes and reload from DB
post.reload
```

### Timestamps

```ruby
# Access timestamps
post.created_at
post.updated_at

# Format timestamps
post.created_at.strftime("%Y-%m-%d %H:%M:%S")

# Time calculations
1.day.ago
2.weeks.ago
3.months.from_now
```

---

## Testing & Debugging

### Benchmark Queries

```ruby
# Time a query
time = Benchmark.measure do
  Post.all.to_a
end
puts time
```

### Show SQL Queries

```ruby
# See what SQL is generated
ActiveRecord::Base.logger = Logger.new(STDOUT)

# Now run queries and see SQL
Post.where(published: true).to_a

# Turn off logging
ActiveRecord::Base.logger = nil
```

### Inspect Query Plan

```ruby
Post.where(published: true).explain
```

---

## Transactions

```ruby
# Wrap in transaction (all or nothing)
ActiveRecord::Base.transaction do
  post = Post.create!(title: "Post 1", body: "Content", author: "Me")
  comment = post.comments.create!(body: "Comment", author: "You")
  # If any error occurs, everything rolls back
end

# Force rollback
ActiveRecord::Base.transaction do
  post = Post.create!(title: "Test", body: "Test", author: "Test")
  raise ActiveRecord::Rollback  # Rolls back without raising error
end
```

---

## Bulk Operations

### Insert Multiple Records

```ruby
# Create many at once (faster)
posts_data = [
  { title: "Post 1", body: "Content 1", author: "John", published: true },
  { title: "Post 2", body: "Content 2", author: "Jane", published: false },
  { title: "Post 3", body: "Content 3", author: "Bob", published: true }
]

Post.create(posts_data)

# Or insert_all (skips validations, faster)
Post.insert_all(posts_data)
```

### Update Multiple Records

```ruby
# Update all matching records
Post.where(author: "John").update_all(published: true)

# Update with calculation
Post.update_all("published = NOT published")
```

---

## Common Laravel → Rails Translations

| Laravel | Rails |
|---------|-------|
| `Post::create([...])` | `Post.create(...)` |
| `Post::find($id)` | `Post.find(id)` |
| `Post::where('published', true)->get()` | `Post.where(published: true)` |
| `Post::all()` | `Post.all` |
| `$post->comments()->create([...])` | `post.comments.create(...)` |
| `Post::with('comments')->get()` | `Post.includes(:comments)` |
| `Post::latest()->get()` | `Post.order(created_at: :desc)` |
| `$post->save()` | `post.save` |
| `$post->update([...])` | `post.update(...)` |
| `$post->delete()` | `post.destroy` |

---

## Helpful Console Commands

```ruby
# Reload console (after code changes)
reload!

# Exit console
exit

# Clear console
system 'clear'

# Get help
help
```

---

## Example Session

```ruby
# Start console
$ rails console

# Create some posts
post1 = Post.create(title: "Rails Guide", body: "Learning Rails", author: "John", published: true)
post2 = Post.create(title: "Ruby Tips", body: "Ruby tricks", author: "Jane", published: true)

# Add comments
post1.comments.create(body: "Great article!", author: "Alice")
post1.comments.create(body: "Very helpful", author: "Bob")

# Query
posts = Post.includes(:comments).where(published: true)
puts posts.count

# Inspect
pp posts.first.as_json(include: :comments)

# Update
post1.update(title: "Updated Rails Guide")

# Delete
post2.destroy

# Count
puts Post.count
puts Comment.count

# Exit
exit
```

---

## Tips

1. Use `reload!` to reload code after making changes (without restarting console)
2. Use `pp` (pretty print) instead of `puts` for better formatting
3. Always test queries in console before using in code
4. Use `.to_sql` to see generated SQL
5. Remember: Rails console is a full Ruby REPL - you can run any Ruby code!

---

Happy exploring! 🚀
