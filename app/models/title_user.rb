class TitleUser < ApplicationRecord
  belongs_to :title
  belongs_to :user
  
  validates :title_id, uniqueness: { scope: :user_id }
  validates :color, presence: true
end
