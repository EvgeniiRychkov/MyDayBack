class AddDeletedToTodos < ActiveRecord::Migration[7.0]
  def change
    add_column :todos, :deleted, :boolean, default: false, null: false
    add_index :todos, [:user_id, :deleted]
  end
end




