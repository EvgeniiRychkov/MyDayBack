class CreateActivities < ActiveRecord::Migration[8.0]
  def change
    create_table :activities do |t|
      t.string :description, null: false
      t.datetime :start_time, null: false
      t.datetime :end_time, null: true
      t.string :color, null: false, default: '#3B82F6'
      t.references :user, null: false, foreign_key: true

      t.timestamps
    end
    
    add_index :activities, :start_time
    add_index :activities, :end_time
  end
end
