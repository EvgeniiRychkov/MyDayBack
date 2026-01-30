class CreateTodos < ActiveRecord::Migration[7.0]
  def change
    create_table :todos do |t|
      t.references :user, null: false, foreign_key: true
      t.string :title, null: false
      t.text :description
      t.boolean :completed, default: false, null: false
      t.integer :position, default: 0, null: false
      t.timestamps
    end

    add_index :todos, [:user_id, :position]
    add_index :todos, [:user_id, :completed]
  end
end














