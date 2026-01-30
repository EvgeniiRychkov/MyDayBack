class AddShareEnabledToUsers < ActiveRecord::Migration[8.0]
  def change
    add_column :users, :share_enabled, :boolean, default: false, null: false
    add_index :users, :share_enabled
  end
end










