class AddGoalTimeToTitleUsers < ActiveRecord::Migration[8.0]
  def change
    add_column :title_users, :goal_time, :integer
  end
end
