class AddNotesToGoals < ActiveRecord::Migration[7.0]
  def change
    add_column :goals, :notes, :text
  end
end


















