class Activity < ApplicationRecord
  include Hashidable
  
  belongs_to :user
  
  validates :description, presence: true
  validates :start_time, presence: true
  validates :color, presence: true
  
  validate :end_time_after_start_time
  
  private
  
  def end_time_after_start_time
    return if end_time.blank? || start_time.blank?
    
    if end_time <= start_time
      errors.add(:end_time, "must be after start time")
    end
  end
end
