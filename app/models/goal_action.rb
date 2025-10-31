class GoalAction < ApplicationRecord
  belongs_to :goal
  
  validates :title, presence: true
  validates :url, format: { with: URI::regexp(%w[http https file]), message: "must be a valid URL" }, allow_blank: true
end
