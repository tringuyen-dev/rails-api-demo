class AddUserToPosts < ActiveRecord::Migration[8.0]
  def change
    # Add user_id column to posts table
    # null: true allows existing posts without a user
    # foreign_key: true ensures referential integrity
    add_reference :posts, :user, null: true, foreign_key: true, index: true
  end
end
