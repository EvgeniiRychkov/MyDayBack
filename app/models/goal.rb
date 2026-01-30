require 'set'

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
  
  # Проверка, является ли день выходным (не рабочим днем)
  def rest_day?(date)
    date_string = date.strftime('%Y-%m-%d')
    
    # Проверяем excluded_rest_dates - если дата исключена, она НЕ выходной
    if excluded_rest_dates.present?
      excluded_dates_strings = excluded_rest_dates.map { |d| d.is_a?(String) ? d : d.strftime('%Y-%m-%d') }
      if excluded_dates_strings.include?(date_string)
        return false
      end
    end
    
    # Проверяем rest_dates для конкретных дат
    if rest_dates.present? && rest_dates.include?(date_string)
      return true
    end
    
    # Проверяем weekdays для дней недели
    if weekdays.present? && weekdays.any?
      return !weekday_included?(date)
    end
    
    false
  end
  
  # Конечная дата цели (для целей по дням, avoidance и counter)
  # Рассчитывается с учетом только рабочих дней (пропускаем выходные)
  def end_date
    return nil unless days_goal? || avoidance_goal? || counter_goal?
    
    # Если нет ограничений по дням недели и нет конкретных выходных дней, используем простой расчет
    if (weekdays.blank? || weekdays.length == 7) && (rest_dates.blank? || rest_dates.empty?)
      return start_date + (days_count - 1).days
    end
    
    # Иначе считаем только рабочие дни
    # start_date - это 1-й рабочий день, нам нужно найти дату, которая будет days_count-м рабочим днем
    current_date = start_date
    working_days_counted = 0
    
    # Продолжаем до тех пор, пока не насчитаем days_count рабочих дней
    loop do
      # Если день не выходной, засчитываем его
      unless rest_day?(current_date)
        working_days_counted += 1
        # Если насчитали нужное количество рабочих дней, это и есть end_date
        break if working_days_counted >= days_count
      end
      
      # Переходим к следующему дню
      current_date += 1.day
    end
    
    current_date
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
      ((days_completed_days_count.to_f / days_count) * 100).round(2)
    elsif hours_goal?
      return 0 if target_hours.zero?
      ((hours_completed.to_f / target_hours) * 100).round(2)
    elsif avoidance_goal?
      return 0 if days_count.zero?
      ((completed_days_count.to_f / days_count) * 100).round(2)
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
      # Для days целей цель завершена, если прошла дата окончания И все рабочие дни были выполнены
      Date.current >= end_date && days_completed_days_count >= days_count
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
    
    # Используем предзагруженные активности, если они есть
    preloaded_activities = instance_variable_get(:@preloaded_activities)
    
    if preloaded_activities
      # Фильтруем предзагруженные активности по названию и дате начала
      activities = preloaded_activities.select do |activity|
        next false unless activity.start_time && activity.end_time
        activity_date = activity.start_time.to_date
        activity.title&.text == title &&
        activity_date >= start_date
      end
    else
      # Находим все активности с таким же названием, начиная с даты начала цели (fallback)
      activities = user.activities.joins(:title).where(
        "titles.text = ? AND end_time IS NOT NULL AND DATE(start_time) >= ?",
        title,
        start_date
      )
    end
    
    # Суммируем время всех активностей
    total_seconds = activities.sum do |activity|
      next 0 unless activity.end_time && activity.start_time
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
  # Оптимизированная версия, которая может работать с предзагруженными активностями
  def avoidance_day_completed?(date, preloaded_activity_dates = nil)
    return false unless avoidance_goal?
    return false if date < start_date || date > end_date
    
    # Если передан набор дат с активностями, используем его
    if preloaded_activity_dates
      !preloaded_activity_dates.include?(date)
    else
      # Иначе загружаем активности для этого дня (fallback для обратной совместимости)
      !user.activities.joins(:title).where(
        "DATE(start_time) = ? AND titles.text = ?",
        date,
        title
      ).exists?
    end
  end
  
  # Количество дней, когда цель была выполнена (для avoidance - когда НЕ делали активность)
  def completed_days_count
    return 0 unless avoidance_goal?
    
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
    
    # Используем предзагруженные активности, если они есть
    preloaded_activities = instance_variable_get(:@preloaded_activities)
    
    if preloaded_activities
      # Фильтруем предзагруженные активности по периоду и названию
      activities = preloaded_activities.select do |activity|
        next false unless activity.start_time
        activity_date = activity.start_time.to_date
        activity.title&.text == title &&
        activity_date >= start_date &&
        activity_date <= end_date_for_calculation
      end
    else
      # Загружаем все активности за весь период одним запросом (fallback)
      activities = user.activities.joins(:title).where(
        "DATE(start_time) >= ? AND DATE(start_time) <= ? AND titles.text = ?",
        start_date,
        end_date_for_calculation,
        title
      )
    end
    
    # Получаем даты, когда была активность
    activity_dates = activities.select { |a| a.start_time }.map { |activity| activity.start_time.to_date }.to_set
    
    completed_days = 0
    
    (start_date..end_date_for_calculation).each do |date|
      # Пропускаем выходные дни - они не засчитываются в выполнение цели
      next if rest_day?(date)
      
      # Для avoidance целей день выполнен, если НЕТ активности с таким же названием
      day_completed = !activity_dates.include?(date)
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
  
  # Проверка выполнения days цели за конкретный день
  # Оптимизированная версия, которая может работать с предзагруженными активностями
  def days_day_completed?(date, preloaded_activities = nil)
    return false unless days_goal?
    return false if date < start_date || date > end_date
    
    # Если переданы предзагруженные активности, используем их
    if preloaded_activities
      day_activities = preloaded_activities.select do |activity|
        activity.start_time.to_date == date && 
        activity.title&.text == title && 
        activity.end_time.present?
      end
    else
      # Иначе загружаем активности для этого дня (fallback для обратной совместимости)
      day_activities = user.activities.joins(:title).where(
        "DATE(start_time) = ? AND titles.text = ? AND end_time IS NOT NULL",
        date,
        title
      )
    end
    
    # Суммируем время всех активностей за день
    total_minutes = day_activities.sum do |activity|
      next 0 unless activity.end_time && activity.start_time
      end_time = activity.end_time
      start_time = activity.start_time
      ((end_time - start_time).to_i / 60.0)
    end
    
    # День выполнен, если суммарное время >= min_minutes_per_day
    total_minutes >= min_minutes_per_day
  end
  
  # Количество дней, когда цель была выполнена (для days целей)
  def days_completed_days_count
    return 0 unless days_goal?
    
    today = Date.current
    
    # Не считаем сегодняшний день выполненным
    end_date_for_calculation = [today - 1.day, end_date].min
    
    # Если цель еще не началась или нет дней для подсчета
    return 0 if start_date > end_date_for_calculation
    
    # Используем предзагруженные активности, если они есть
    preloaded_activities = instance_variable_get(:@preloaded_activities)
    
    if preloaded_activities
      # Фильтруем предзагруженные активности по периоду и названию
      activities = preloaded_activities.select do |activity|
        next false unless activity.start_time && activity.end_time
        activity_date = activity.start_time.to_date
        activity.title&.text == title &&
        activity_date >= start_date &&
        activity_date <= end_date_for_calculation
      end
    else
      # Загружаем все активности за весь период одним запросом (fallback)
      activities = user.activities.joins(:title).where(
        "DATE(start_time) >= ? AND DATE(start_time) <= ? AND titles.text = ? AND end_time IS NOT NULL",
        start_date,
        end_date_for_calculation,
        title
      )
    end
    
    # Группируем активности по датам (фильтруем только те, у которых есть start_time)
    activities_with_dates = activities.select { |a| a.start_time }
    activities_by_date = activities_with_dates.group_by { |activity| activity.start_time.to_date }
    
    completed_days = 0
    
    (start_date..end_date_for_calculation).each do |date|
      # Пропускаем выходные дни - они не засчитываются в выполнение цели
      next if rest_day?(date)
      
      # Получаем активности за этот день
      day_activities = activities_by_date[date] || []
      
      # Суммируем время всех активностей за день
      total_minutes = day_activities.sum do |activity|
        next 0 unless activity.end_time && activity.start_time
        end_time = activity.end_time
        start_time = activity.start_time
        ((end_time - start_time).to_i / 60.0)
      end
      
      # День выполнен, если суммарное время >= min_minutes_per_day
      if total_minutes >= min_minutes_per_day
        completed_days += 1
      end
    end
    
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
      # Пропускаем выходные дни - они не засчитываются в выполнение цели
      next if rest_day?(date)
      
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



