class AddWeekdaysToGoals < ActiveRecord::Migration[7.2]
  def change
    add_column :goals, :weekdays, :string, array: true, default: ['mon', 'tue', 'wed', 'thu', 'fri', 'sat', 'sun']
  end
end










