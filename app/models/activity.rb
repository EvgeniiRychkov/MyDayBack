class Activity < ApplicationRecord
  include Hashidable
  
  belongs_to :user
  belongs_to :title
  
  validates :start_time, presence: true
  validates :color, presence: true
  
  validate :end_time_after_start_time
  
  # Делегируем description к title
  delegate :description, to: :title, allow_nil: true
  
  # Метод для получения текста из title
  def description
    title&.text
  end
  
  # Метод для получения цвета из title
  def color
    title&.color_for_user(user) || '#3B82F6'
  end

  # Метод для получения sentiment из title
  def sentiment
    title&.sentiment_for_user(user) || 'neutral'
  end

  # Метод для получения цели времени из title
  def goal_time
    title&.goal_time_for_user(user)
  end
  
  # Callbacks для управления связями с пользователями
  after_create :associate_title_with_user
  after_update :handle_title_change, if: :saved_change_to_title_id?
  after_destroy :disassociate_title_from_user
  
  private
  
  def end_time_after_start_time
    return if end_time.blank? || start_time.blank?
    
    if end_time <= start_time
      errors.add(:end_time, "must be after start time")
    end
  end
  
  def associate_title_with_user
    title.associate_with_user(user)
  end
  
  def handle_title_change
    # Отвязать старый title от пользователя
    if title_id_previously_was
      old_title = Title.find_by(id: title_id_previously_was)
      old_title&.disassociate_from_user(user)
    end
    
    # Привязать новый title к пользователю
    title.associate_with_user(user)
  end
  
  def disassociate_title_from_user
    title.disassociate_from_user(user)
  end
end
