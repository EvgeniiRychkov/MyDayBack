class Title < ApplicationRecord
  include Hashidable
  
  has_many :title_users, dependent: :destroy
  has_many :users, through: :title_users
  
  validates :text, presence: true, uniqueness: true
  
  # Увеличить счетчик использования
  def increment_usage!
    increment!(:usage_count)
  end
  
  # Уменьшить счетчик использования
  def decrement_usage!
    decrement!(:usage_count)
    # Удаляем title только если он больше не используется ни одним пользователем
    if usage_count <= 0 && title_users.count == 0
      destroy
    end
  end
  
  # Найти или создать title по тексту
  def self.find_or_create_by_text(text)
    title = find_by(text: text.strip)
    if title
      title.increment_usage!
      title
    else
      create!(text: text.strip, usage_count: 1)
    end
  end
  
  # Связать title с пользователем
  def associate_with_user(user)
    title_users.find_or_create_by(user: user)
  end
  
  # Отвязать title от пользователя
  def disassociate_from_user(user)
    # Проверяем, есть ли еще активности у этого пользователя с данным title
    remaining_activities = user.activities.where(title: self).count
    
    # Удаляем TitleUser только если у пользователя больше нет активностей с этим title
    if remaining_activities == 0
      title_user = title_users.find_by(user: user)
      if title_user
        title_user.destroy
        decrement_usage!
      end
    else
      # Просто уменьшаем счетчик использования, но не удаляем TitleUser
      decrement_usage!
    end
  end
  
  # Получить цвет для пользователя
  def color_for_user(user)
    # Сначала пытаемся найти в предзагруженных данных
    title_user = title_users.find { |tu| tu.user_id == user.id }
    return title_user.color if title_user
    
    # Если не найдено в предзагруженных данных, делаем запрос к БД
    title_user = title_users.find_by(user: user)
    title_user&.color || '#3B82F6'
  end
  
  # Установить цвет для пользователя
  def set_color_for_user(user, color)
    title_user = title_users.find_by(user: user)
    if title_user
      title_user.update(color: color)
    else
      title_users.create(user: user, color: color)
    end
  end

  def sentiment_for_user(user)
    # Сначала пытаемся найти в предзагруженных данных
    title_user = title_users.find { |tu| tu.user_id == user.id }
    return title_user.sentiment if title_user
    
    # Если не найдено в предзагруженных данных, делаем запрос к БД
    title_user = title_users.find_by(user: user)
    title_user&.sentiment || 'neutral'
  end

  def set_sentiment_for_user(user, sentiment)
    title_user = title_users.find_by(user: user)
    if title_user
      title_user.update(sentiment: sentiment)
    else
      title_users.create(user: user, sentiment: sentiment)
    end
  end

  # Получить цель времени для пользователя
  def goal_time_for_user(user)
    # Сначала пытаемся найти в предзагруженных данных
    title_user = title_users.find { |tu| tu.user_id == user.id }
    return title_user.goal_time if title_user
    
    # Если не найдено в предзагруженных данных, делаем запрос к БД
    title_user = title_users.find_by(user: user)
    title_user&.goal_time
  end

  # Установить цель времени для пользователя
  def set_goal_time_for_user(user, goal_time)
    title_user = title_users.find_by(user: user)
    if title_user
      title_user.update(goal_time: goal_time)
    else
      title_users.create(user: user, goal_time: goal_time)
    end
  end
end
