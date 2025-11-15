class AddDeferredToTodos < ActiveRecord::Migration[7.0]
  def change
    add_column :todos, :deferred, :boolean, default: false, null: false
    add_index :todos, [:user_id, :deferred]
  end
end



