class Goal < ApplicationRecord
  include Hashidable
  
  belongs_to :user
  has_many :goal_actions, dependent: :destroy
  
  validates :title, presence: true
  validates :start_date, presence: true
  validates :goal_type, presence: true, inclusion: { in: %w[days hours avoidance counter] }
  validates :days_count, presence: true, numericality: { greater_than: 0 }, if: :days_goal?
  validates :target_hours, presence: true, numericality: { greater_than: 0 }, if: :hours_goal?
  validates :days_count, presence: true, numericality: { greater_than: 0 }, if: :avoidance_goal?
  validates :days_count, presence: true, numericality: { greater_than: 0 }, if: :counter_goal?
  validates :target_count, presence: true, numericality: { greater_than: 0 }, if: :counter_goal?
  validates :min_minutes_per_day, presence: true, numericality: { greater_than: 0 }, if: :days_goal?
  
  # Валидация дней недели
  validates :weekdays, presence: true
  validate :weekdays_validation
  
  def weekdays_validation
    return if weekdays.blank?
    
    valid_weekdays = %w[mon tue wed thu fri sat sun]
    invalid_days = weekdays - valid_weekdays
    
    if invalid_days.any?
      errors.add(:weekdays, "contains invalid day names: #{invalid_days.join(', ')}")
    end
  end
  
  # Скоупы для фильтрации
  scope :active, -> { where(archived: false) }
  scope :archived, -> { where(archived: true) }
  scope :completed, -> { where('prize_earned = ? OR prize_claimed = ?', true, true) }
  scope :days_goals, -> { where(goal_type: 'days') }
  scope :hours_goals, -> { where(goal_type: 'hours') }
  scope :avoidance_goals, -> { where(goal_type: 'avoidance') }
  scope :counter_goals, -> { where(goal_type: 'counter') }
  
  # Методы для определения типа цели
  def days_goal?
    goal_type == 'days'
  end
  
  def hours_goal?
    goal_type == 'hours'
  end
  
  def avoidance_goal?
    goal_type == 'avoidance'
  end
  
  def counter_goal?
    goal_type == 'counter'
  end
  
  # Проверка, входит ли день недели в список выбранных дней
  def weekday_included?(date)
    return true if weekdays.blank? # Если дней недели не указано, все дни включены
    
    day_name = date.strftime('%a').downcase
    day_mapping = {
      'mon' => 'mon',
      'tue' => 'tue',
      'wed' => 'wed',
      'thu' => 'thu',
      'fri' => 'fri',
      'sat' => 'sat',
      'sun' => 'sun'
    }
    
    day_key = day_mapping[day_name]
    weekdays.include?(day_key)
  end
  
  # Конечная дата цели (для целей по дням, avoidance и counter)
  def end_date
    return nil unless days_goal? || avoidance_goal? || counter_goal?
    start_date + (days_count - 1).days
  end
  
  # Сколько дней прошло с начала цели (для целей по дням, avoidance и counter)
  def days_passed
    return 0 unless days_goal? || avoidance_goal? || counter_goal?
    return 0 if Date.current < start_date
    return days_count if Date.current > end_date
    (Date.current - start_date).to_i + 1
  end
  
  # Процент выполнения цели
  def progress_percentage
    if days_goal?
      return 0 if days_count.zero?
      ((days_passed.to_f / days_count) * 100).round(2)
    elsif hours_goal?
      return 0 if target_hours.zero?
      ((hours_completed.to_f / target_hours) * 100).round(2)
    elsif avoidance_goal?
      return 0 if days_count.zero?
      ((days_passed.to_f / days_count) * 100).round(2)
    elsif counter_goal?
      return 0 if target_count.zero?
      ((counter_completed_days.to_f / days_count) * 100).round(2)
    else
      0
    end
  end
  
  # Цель завершена?
  def completed?
    if days_goal?
      Date.current >= end_date
    elsif hours_goal?
      hours_completed >= target_hours
    elsif avoidance_goal?
      # Для avoidance целей цель завершена, если прошла дата окончания И все дни были избежаны
      Date.current >= end_date && completed_days_count >= days_count
    elsif counter_goal?
      # Для counter целей цель завершена, если прошла дата окончания И все дни были выполнены
      Date.current >= end_date && counter_completed_days >= days_count
    else
      false
    end
  end
  
  # Количество часов, потраченных на цель (для целей по времени)
  def hours_completed
    return 0 unless hours_goal?
    
    # Находим все активности с таким же названием, начиная с даты начала цели
    activities = user.activities.joins(:title).where(
      "titles.text = ? AND end_time IS NOT NULL AND DATE(start_time) >= ?",
      title,
      start_date
    )
    
    # Суммируем время всех активностей
    total_seconds = activities.sum do |activity|
      end_time = activity.end_time
      start_time = activity.start_time
      (end_time - start_time).to_i
    end
    
    # Конвертируем секунды в часы
    total_seconds / 3600.0
  end
  
  # Цель активна?
  def active?
    !archived
  end
  
  # Приз заработан?
  def prize_earned?
    prize_earned
  end
  
  # Приз получен?
  def prize_claimed?
    prize_claimed
  end
  
  # Проверка выполнения avoidance цели за конкретный день
  def avoidance_day_completed?(date)
    return false unless avoidance_goal?
    return false if date < start_date || date > end_date
    
    # Для avoidance целей день выполнен, если НЕТ активности с таким же названием
    !user.activities.joins(:title).where(
      "DATE(start_time) = ? AND titles.text = ?",
      date,
      title
    ).exists?
  end
  
  # Количество дней, когда цель была выполнена (для avoidance - когда НЕ делали активность)
  def completed_days_count
    return 0 unless avoidance_goal?
    
    completed_days = 0
    today = Date.current
    
    # Для avoidance целей не считаем сегодняшний день выполненным
    end_date_for_calculation = [today - 1.day, end_date].min
    
    Rails.logger.info "=== AVOIDANCE DEBUG ==="
    Rails.logger.info "Goal: #{title}"
    Rails.logger.info "Start date: #{start_date}"
    Rails.logger.info "End date: #{end_date}"
    Rails.logger.info "Today: #{today}"
    Rails.logger.info "End date for calculation: #{end_date_for_calculation}"
    
    # Если цель еще не началась или нет дней для подсчета
    if start_date > end_date_for_calculation
      Rails.logger.info "Goal not started yet or no days to calculate"
      Rails.logger.info "=== END DEBUG ==="
      return 0
    end
    
    (start_date..end_date_for_calculation).each do |date|
      day_completed = avoidance_day_completed?(date)
      Rails.logger.info "Date #{date}: completed = #{day_completed}"
      
      if day_completed
        completed_days += 1
        Rails.logger.info "Added 1 to completed_days. Total: #{completed_days}"
      end
    end
    
    Rails.logger.info "Final completed_days: #{completed_days}"
    Rails.logger.info "=== END DEBUG ==="
    
    completed_days
  end
  
  # Методы для работы со счетчиком
  
  # Получить значение счетчика для конкретной даты
  def counter_value_for_date(date)
    date_string = date.strftime('%Y-%m-%d')
    counter_values[date_string] || 0
  end
  
  # Установить значение счетчика для конкретной даты
  def set_counter_value_for_date(date, value)
    date_string = date.strftime('%Y-%m-%d')
    self.counter_values = counter_values.merge(date_string => value.to_i)
    save!
  end
  
  # Увеличить значение счетчика для конкретной даты
  def increment_counter_for_date(date)
    current_value = counter_value_for_date(date)
    set_counter_value_for_date(date, current_value + 1)
  end
  
  # Уменьшить значение счетчика для конкретной даты
  def decrement_counter_for_date(date)
    current_value = counter_value_for_date(date)
    new_value = [current_value - 1, 0].max
    set_counter_value_for_date(date, new_value)
  end
  
  # Проверить, выполнена ли цель счетчика за конкретный день
  def counter_day_completed?(date)
    return false unless counter_goal?
    return false if date < start_date || date > end_date
    
    counter_value_for_date(date) >= target_count
  end
  
  # Количество дней, когда цель счетчика была выполнена
  def counter_completed_days
    return 0 unless counter_goal?
    
    completed_days = 0
    today = Date.current
    
    # Не считаем сегодняшний день выполненным
    end_date_for_calculation = [today - 1.day, end_date].min
    
    # Если цель еще не началась или нет дней для подсчета
    return 0 if start_date > end_date_for_calculation
    
    (start_date..end_date_for_calculation).each do |date|
      if counter_day_completed?(date)
        completed_days += 1
      end
    end
    
    completed_days
  end
  
  # Общее количество выполнений за все дни
  def total_counter_value
    return 0 unless counter_goal?
    counter_values.values.sum
  end
end



