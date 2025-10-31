class AddMinMinutesPerDayToGoals < ActiveRecord::Migration[7.0]
  def change
    add_column :goals, :min_minutes_per_day, :integer, default: 0
  end
end
