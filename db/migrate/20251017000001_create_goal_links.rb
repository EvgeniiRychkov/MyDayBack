class CreateGoalLinks < ActiveRecord::Migration[7.0]
  def change
    create_table :goal_links do |t|
      t.references :goal, null: false, foreign_key: true
      t.string :title, null: false
      t.text :url, null: false
      t.text :description
      t.timestamps
    end
  end
end









