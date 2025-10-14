# Rails Enum `super` - Live Demo

Practical demonstration of how `super` works with Rails enums.

---

## Quick Answer

**What does this do?**

```ruby
def admin?
  super  # Calls the enum-generated admin? method
end
```

**Answer:** It calls the method that Rails automatically generated from the enum definition. The `super` keyword means "call the parent/previous version of this method."

---

## The Magic Explained Simply

### 1. Rails Generates Methods Automatically

When you write:

```ruby
enum :role, { guest: 0, user: 1, moderator: 2, admin: 3 }
```

Rails **secretly creates** these methods for you:

```ruby
# Rails generates these behind the scenes:
def guest?
  self.role == "guest"
end

def user?
  self.role == "user"
end

def moderator?
  self.role == "moderator"
end

def admin?
  self.role == "admin"  # ← This is what super calls!
end
```

### 2. You Can Override and Still Call Original

```ruby
# Your override
def admin?
  puts "Checking if admin..."
  super  # ← Calls the Rails-generated admin? method above
end
```

**This is like saying:** "Do what you normally do (check the enum), but I want to add something extra."

---

## Try It Yourself

### In Rails Console

```bash
docker-compose run --rm web rails console
```

### Test 1: See the Enum-Generated Methods

```ruby
# Get a user
user = User.first

# Call the enum method directly
user.admin?
# => true or false

# Check where the method comes from
user.method(:admin?).owner
# => Shows the module where admin? is defined
```

### Test 2: See What Methods Were Generated

```ruby
# List all role-related methods
User.instance_methods.grep(/admin|moderator|guest/).sort
# => [:admin!, :admin?, :guest!, :guest?, :moderator!, :moderator?, ...]

# See the enum mapping
User.roles
# => {"guest"=>0, "user"=>1, "moderator"=>2, "admin"=>3}
```

### Test 3: Understanding Super

```ruby
# Without super - custom logic
class Example
  def greet
    "Hello from Example"
  end
end

class Child < Example
  def greet
    "Hi!"  # Replaces parent method
  end
end

Child.new.greet  # => "Hi!"

# With super - calls parent
class ChildWithSuper < Example
  def greet
    parent_greeting = super
    "#{parent_greeting} and Hello from Child"
  end
end

ChildWithSuper.new.greet  # => "Hello from Example and Hello from Child"
```

---

## Real Examples

### Example 1: Just Documentation (Your Current Code)

```ruby
def admin?
  super  # Just calls enum method - no extra logic
end
```

**Why?** Makes it explicit that the method exists. You could remove this entirely.

### Example 2: Add Logging

```ruby
def admin?
  result = super
  Rails.logger.info("Admin check for user #{id}: #{result}")
  result
end
```

**Why?** Track when admin privileges are checked.

### Example 3: Add Business Logic

```ruby
def admin?
  # Suspended users can't be admin
  return false if suspended?

  # Otherwise, check the actual role
  super
end
```

**Why?** Add conditions on top of the role check.

### Example 4: Performance Optimization

```ruby
def admin?
  # Cache the result
  @is_admin ||= super
end
```

**Why?** Avoid repeated database queries.

---

## Visual Explanation

### How Method Lookup Works

```
user.admin? is called
    ↓
Ruby looks for admin? in User class
    ↓
Found! User#admin? calls super
    ↓
Ruby goes up one level (to EnumMethods module)
    ↓
Found! EnumMethods#admin? checks: self.role == "admin"
    ↓
Returns true or false
```

### Code Flow

```ruby
user = User.new(role: :admin)

# When you call:
user.admin?

# This happens:
# 1. Enters User#admin?
def admin?
  # 2. Calls super
  super
    # 3. Goes to enum-generated method
    # 4. Checks: self.role == "admin"
    # 5. Returns true
end
# 6. Returns the result
# => true
```

---

## Common Questions

### Q: Can I remove the `super` line?

**A:** If your method **only** calls `super` with no other logic, yes! These are identical:

```ruby
# Option 1: With override (current)
def admin?
  super
end
user.admin?  # Works

# Option 2: Without override (cleaner)
# (remove the method entirely)
user.admin?  # Still works!
```

### Q: What if I don't use `super`?

**A:** Then you're **completely replacing** the enum method:

```ruby
def admin?
  # No super - custom logic only
  permissions.include?("admin_access")
end

user.admin?  # Uses YOUR logic, ignores the enum
```

### Q: Can I call super with arguments?

**A:** Only if the parent method accepts them:

```ruby
# ❌ Wrong - enum admin? takes no arguments
def admin?(include_moderator = false)
  super(include_moderator)  # ERROR!
end

# ✅ Right - no arguments
def admin?
  super
end
```

### Q: What's the difference from calling the enum directly?

**A:** These are different:

```ruby
# Calls YOUR method (which calls super)
def admin?
  puts "Custom logic"
  super
end
user.admin?  # Prints "Custom logic", then checks enum

# Direct enum check
user.role == "admin"  # Directly checks the value, no custom logic
```

---

## When to Use This Pattern

### ✅ Use `super` when you want to:

1. **Add logging** around enum checks
2. **Add conditions** before/after checking the enum
3. **Cache results** of enum checks
4. **Wrap** enum logic with custom behavior
5. **Document** that a method exists (though removal is cleaner)

### ❌ Don't use `super` when:

1. **No override needed** - Just use `user.admin?` directly
2. **Completely replacing** - Write custom logic without super
3. **Making code confusing** - If it doesn't add value, remove it

---

## Simplified Analogy

Think of it like inheritance in everyday life:

```ruby
class Parent
  def cook
    "Makes pasta"
  end
end

class Child < Parent
  def cook
    super  # Do what parent does
  end
end

Child.new.cook  # => "Makes pasta"
```

vs

```ruby
class Child < Parent
  def cook
    super + " with extra cheese"  # Enhance parent's cooking
  end
end

Child.new.cook  # => "Makes pasta with extra cheese"
```

**In your User model:**
- **Parent** = Rails enum (auto-generates `admin?`)
- **Child** = User class (optionally overrides `admin?`)
- **super** = "Use what parent created"

---

## Bottom Line

In your current code:

```ruby
def admin?
  super  # Uses enum-generated admin? method
end
```

**This is purely documentation.** It says: "Hey, there's an `admin?` method here, and it comes from the enum."

You can **safely remove it** and just use `user.admin?` directly - it will work exactly the same!

**Keep it if:** You want to make it clear the method exists, or plan to add custom logic later.

**Remove it if:** You prefer cleaner code without unnecessary overrides.

---

## Try This Exercise

Comment out the `admin?` method in your User model and test:

```ruby
# Comment this out:
# def admin?
#   super
# end

# In console:
user = User.first
user.admin?  # Still works! Calls enum method directly
```

See? The enum method works with or without your override! 🎉

---

**The magic is that Rails creates methods for you, and `super` lets you call them while adding your own twist!**
