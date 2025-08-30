class CreateTitles < ActiveRecord::Migration[8.0]
  def change
    create_table :titles do |t|
      t.string :text, null: false
      t.integer :usage_count, default: 0, null: false

      t.timestamps
    end
    
    add_index :titles, :text, unique: true
  end
end
