class Api::V1::PublicGoalsController < Api::BaseController
  # Публичный доступ без аутентификации
  skip_before_action :authenticate_user!

  def index
    begin
      # Находим пользователя по ID
      user = User.find_by(id: params[:user_id])
      
      if user.nil?
        render json: { error: 'User not found' }, status: :not_found
        return
      end

      unless user.respond_to?(:share_enabled) && user.share_enabled?
        render json: { error: 'Sharing is disabled for this user' }, status: :forbidden
        return
      end

      # Получаем активные цели пользователя
      goals = user.goals.active.select { |goal| !goal.completed? }
      
      # Предзагружаем все активности пользователя одним запросом для оптимизации
      # Это нужно для методов days_completed_days_count и completed_days_count
      all_activities = user.activities.joins(:title).where.not(end_time: nil).includes(:title).to_a
      
      # Кэшируем активности в переменной класса для использования в методах модели
      goals.each do |goal|
        # Сохраняем предзагруженные активности в объекте goal для использования в методах
        goal.instance_variable_set(:@preloaded_activities, all_activities)
      end
      
      # Форматируем цели
      formatted_goals = goals.map { |goal| format_goal(goal) }
      
      render json: formatted_goals
    rescue => e
      Rails.logger.error "Error in PublicGoalsController#index: #{e.message}"
      Rails.logger.error e.backtrace.join("\n")
      render json: { error: 'Internal server error', message: e.message }, status: :internal_server_error
    end
  end

  private

  def format_goal(goal)
    begin
      goal.as_json(only: [:id, :title, :description, :start_date, :days_count, :prize_image, :goal_type, :target_hours, :min_minutes_per_day, :target_count, :counter_values, :rest_dates, :weekdays]).merge({
        hashid: goal.hashid,
        end_date: goal.end_date,
        days_passed: goal.days_passed,
        progress_percentage: goal.progress_percentage,
        completed: goal.completed?,
        active: goal.active?,
        hours_completed: goal.hours_completed,
        completed_days_count: goal.completed_days_count,
        days_completed_days_count: goal.days_completed_days_count,
        counter_completed_days: goal.counter_completed_days,
        total_counter_value: goal.total_counter_value,
        goal_actions: [] # Не показываем действия в публичном виде
      })
    rescue => e
      Rails.logger.error "Error formatting goal #{goal.id}: #{e.message}"
      Rails.logger.error e.backtrace.join("\n")
      # Возвращаем базовую информацию о цели без вычисляемых полей
      goal.as_json(only: [:id, :title, :description, :start_date, :days_count, :prize_image, :goal_type, :target_hours, :min_minutes_per_day, :target_count, :counter_values, :rest_dates, :weekdays]).merge({
        hashid: goal.hashid,
        end_date: goal.end_date,
        completed: false,
        active: goal.active?,
        hours_completed: 0,
        completed_days_count: 0,
        days_completed_days_count: 0,
        counter_completed_days: 0,
        total_counter_value: 0,
        goal_actions: []
      })
    end
  end
end

