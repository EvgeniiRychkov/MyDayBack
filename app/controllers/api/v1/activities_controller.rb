class Api::V1::ActivitiesController < Api::BaseController
  before_action :authenticate_user!
  before_action :set_activity, only: [:show, :update, :destroy]

  def index
    start_date = params[:start_date] ? DateTime.parse(params[:start_date]) : DateTime.current.beginning_of_week
    end_date = params[:end_date] ? DateTime.parse(params[:end_date]) : start_date.end_of_week
    
    # Конвертируем в локальный часовой пояс для SQL запроса
    start_date_local = start_date.in_time_zone('Pacific Time (US & Canada)')
    end_date_local = end_date.in_time_zone('Pacific Time (US & Canada)')
    
    # Показываем активности текущего пользователя, которые пересекают указанный диапазон
    # Исключаем активные активности (end_time = null)
    @activities = current_user.activities.preload(title: :title_users).where(
      'end_time IS NOT NULL AND start_time <= ? AND end_time >= ?',
      end_date_local.end_of_day,
      start_date_local.beginning_of_day
    ).order(:start_time)
    
    activities_data = @activities.map do |activity|
      format_activity_with_computed_fields(activity)
    end
    
    render json: activities_data
  end

  def show
    render json: format_activity_with_computed_fields(@activity)
  end

  def create
    # Сначала попробуем найти существующий title с целями для этого пользователя
    existing_title = current_user.titles.joins(:title_users)
                                .where(text: activity_params[:description])
                                .where.not(title_users: { goal_time: nil })
                                .first
    
    if existing_title
      # Используем существующий title с целями
      title = existing_title
      title.increment_usage!
    else
      # Найти или создать title
      title = Title.find_or_create_by_text(activity_params[:description])
      
      # Установить цвет для title и пользователя только если его еще нет
      if activity_params[:color]
        existing_color = title.color_for_user(current_user)
        if existing_color == '#3B82F6' # Если цвет не был установлен ранее
          title.set_color_for_user(current_user, activity_params[:color])
        end
      end

      # Установить sentiment для title и пользователя
      if activity_params[:sentiment]
        title.set_sentiment_for_user(current_user, activity_params[:sentiment])
      end

      # Установить цель времени для title и пользователя
      if activity_params[:goal_time]
        title.set_goal_time_for_user(current_user, activity_params[:goal_time])
      end
    end
    
    # Создать активность с найденным title и текущим пользователем
    activity_data = activity_params.except(:description, :color, :sentiment, :goal_time)
    @activity = Activity.new(activity_data.merge(title: title, user: current_user))
    
    if @activity.save
      render json: format_activity_with_computed_fields(@activity), status: :created
    else
      render json: { errors: @activity.errors.full_messages }, status: :unprocessable_entity
    end
  end

  def update
    # Если изменилось описание, нужно обновить title
    if activity_params[:description] && activity_params[:description] != @activity.title.text
      # Найти или создать новый title
      new_title = Title.find_or_create_by_text(activity_params[:description])
      
      # Установить цвет для нового title
      if activity_params[:color]
        new_title.set_color_for_user(@activity.user, activity_params[:color])
      end

      # Установить sentiment для нового title
      if activity_params[:sentiment]
        new_title.set_sentiment_for_user(@activity.user, activity_params[:sentiment])
      end

      # Установить цель времени для нового title
      if activity_params[:goal_time]
        new_title.set_goal_time_for_user(@activity.user, activity_params[:goal_time])
      end
      
      # Обновить активность с новым title
      activity_data = activity_params.except(:description, :color, :sentiment, :goal_time)
      @activity.assign_attributes(activity_data.merge(title: new_title))
    else
      # Обновить цвет для текущего title
      if activity_params[:color]
        @activity.title.set_color_for_user(@activity.user, activity_params[:color])
      end

      # Обновить sentiment для текущего title
      if activity_params[:sentiment]
        @activity.title.set_sentiment_for_user(@activity.user, activity_params[:sentiment])
      end

      # Обновить цель времени для текущего title
      if activity_params[:goal_time]
        @activity.title.set_goal_time_for_user(@activity.user, activity_params[:goal_time])
      end
      
      # Обновить только остальные поля
      @activity.assign_attributes(activity_params.except(:description, :color, :sentiment, :goal_time))
    end
    
    if @activity.save
      render json: format_activity_with_computed_fields(@activity)
    else
      render json: { errors: @activity.errors.full_messages }, status: :unprocessable_entity
    end
  end

  def destroy
    @activity.destroy
    head :no_content
  end

  # Получить текущую активную задачу
  def current
    @current_activity = current_user.activities.includes(title: :title_users).where(end_time: nil).first
    render json: @current_activity ? format_activity_with_computed_fields(@current_activity) : nil
  end

  # Остановить текущую активную задачу
  def stop_current
    @current_activity = current_user.activities.includes(title: :title_users).where(end_time: nil).first
    
    if @current_activity
      @current_activity.update(end_time: Time.current)
      render json: format_activity_with_computed_fields(@current_activity)
    else
      render json: { error: 'No active activity found' }, status: :not_found
    end
  end
  
  # Получить все titles
  def titles
    @titles = Title.order(:description)
    render json: @titles.as_json(methods: [:hashid])
  end

  # Получить все активности, включая активные
  def all_activities
    @activities = current_user.activities.includes(title: :title_users).order(:start_time)
    
    activities_data = @activities.map do |activity|
      format_activity_with_computed_fields(activity)
    end
    
    render json: activities_data
  end

  # Обновить все активности с одинаковым названием
  def update_by_title
    title = params[:title]
    update_data = params[:update_data]
    
    # Найти все активности текущего пользователя с таким названием
    activities_to_update = current_user.activities.joins(:title).where(titles: { text: title })
    
    if activities_to_update.empty?
      render json: { error: 'No activities found with this title' }, status: :not_found
      return
    end
    
    # Обновить title и связанные данные
    title_record = activities_to_update.first.title
    
    if update_data[:description] && update_data[:description] != title
      # Создать новый title
      new_title = Title.find_or_create_by_text(update_data[:description])
      title_record = new_title
    end
    
    # Обновить цвет, sentiment и goal_time для title и пользователя
    if update_data[:color]
      title_record.set_color_for_user(current_user, update_data[:color])
    end
    
    if update_data[:sentiment]
      title_record.set_sentiment_for_user(current_user, update_data[:sentiment])
    end
    
    if update_data[:goal_time]
      title_record.set_goal_time_for_user(current_user, update_data[:goal_time])
    end
    
    # Обновить все активности с новым title
    activities_to_update.update_all(title_id: title_record.id) if title_record != activities_to_update.first.title
    
    render json: { message: "Updated #{activities_to_update.count} activities", title: title_record.text }
  end

  private

  def set_activity
    @activity = current_user.activities.includes(title: :title_users).find(params[:id])
  end

  def activity_params
    params.require(:activity).permit(:description, :start_time, :end_time, :color, :comment, :sentiment, :goal_time)
  end

  # Приватный метод для форматирования активности с вычисляемыми полями
  def format_activity_with_computed_fields(activity)
    activity_data = activity.as_json(include: { title: { only: [:text] } })
    
    # Используем предзагруженные title_users без дополнительных запросов
    # Важно: используем select вместо find с блоком для работы с предзагруженными данными
    title_user = activity.title.title_users.select { |tu| tu.user_id == current_user.id }.first
    
    activity_data.merge({
      hashid: activity.hashid,
      color: title_user&.color || '#3B82F6',
      sentiment: title_user&.sentiment || 'neutral',
      goal_time: title_user&.goal_time
    })
  end
end