class AddRestDatesToGoals < ActiveRecord::Migration[7.2]
  def change
    add_column :goals, :rest_dates, :date, array: true, default: []
  end
end











