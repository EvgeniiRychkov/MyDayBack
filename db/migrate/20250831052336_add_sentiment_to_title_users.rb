class AddSentimentToTitleUsers < ActiveRecord::Migration[8.0]
  def change
    add_column :title_users, :sentiment, :string
  end
end
