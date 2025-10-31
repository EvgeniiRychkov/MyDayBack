class CreateGoalActions < ActiveRecord::Migration[7.0]
  def change
    create_table :goal_actions do |t|
      t.references :goal, null: false, foreign_key: true
      t.string :title, null: false
      t.text :url
      t.text :description
      t.timestamps
    end
  end
end
