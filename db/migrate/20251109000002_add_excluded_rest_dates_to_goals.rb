class AddExcludedRestDatesToGoals < ActiveRecord::Migration[7.0]
  def change
    add_column :goals, :excluded_rest_dates, :date, array: true, default: []
  end
end




