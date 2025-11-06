class AddGoalTypeToGoals < ActiveRecord::Migration[8.0]
  def change
    add_column :goals, :goal_type, :string, default: 'days', null: false
    add_column :goals, :target_hours, :integer
  end
end













