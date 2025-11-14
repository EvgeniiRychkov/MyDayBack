class GoalLink < ApplicationRecord
  belongs_to :goal
  
  validates :title, presence: true
  validates :url, presence: true, format: { with: URI::regexp(%w[http https]), message: "must be a valid URL" }
end


















