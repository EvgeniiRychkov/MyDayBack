class CreateSteps < ActiveRecord::Migration[7.0]
  def change
    create_table :steps do |t|
      t.references :todo, null: false, foreign_key: true
      t.string :title, null: false
      t.boolean :completed, default: false, null: false
      t.integer :position, default: 0, null: false
      t.timestamps
    end

    add_index :steps, [:todo_id, :position]
    add_index :steps, [:todo_id, :completed]
  end
end














