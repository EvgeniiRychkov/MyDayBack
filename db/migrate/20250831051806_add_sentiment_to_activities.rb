class AddSentimentToActivities < ActiveRecord::Migration[8.0]
  def change
    add_column :activities, :sentiment, :string
  end
end
