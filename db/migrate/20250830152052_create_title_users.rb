class CreateTitleUsers < ActiveRecord::Migration[8.0]
  def change
    create_table :title_users do |t|
      t.references :title, null: false, foreign_key: true
      t.references :user, null: false, foreign_key: true
      t.string :color, null: false, default: '#3B82F6'

      t.timestamps
    end
    
    add_index :title_users, [:title_id, :user_id], unique: true
  end
end
