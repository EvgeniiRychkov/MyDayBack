class AddCounterFieldsToGoals < ActiveRecord::Migration[7.0]
  def change
    add_column :goals, :target_count, :integer
    add_column :goals, :counter_values, :jsonb, default: {}
    add_index :goals, :counter_values, using: :gin
  end
end















