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
    @activities = current_user.activities.where(
      'end_time IS NOT NULL AND start_time <= ? AND end_time >= ?',
      end_date_local.end_of_day,
      start_date_local.beginning_of_day
    ).order(:start_time)
    
    # Отладочная информация
    Rails.logger.info "Request params: #{params.inspect}"
    Rails.logger.info "Original date range: #{start_date} to #{end_date}"
    Rails.logger.info "Local date range: #{start_date_local} to #{end_date_local}"
    Rails.logger.info "SQL query range: #{start_date_local.beginning_of_day} to #{end_date_local.end_of_day}"
    Rails.logger.info "Found #{@activities.count} activities"
    Rails.logger.info "Activities: #{@activities.pluck(:id, :start_time, :end_time)}"
    
    # Проверим все активности текущего пользователя в базе
    all_activities = current_user.activities.where('end_time IS NOT NULL').order(:start_time)
    Rails.logger.info "All activities for current user in DB: #{all_activities.pluck(:id, :start_time, :end_time)}"
    
    render json: @activities.as_json(methods: [:hashid, :color, :sentiment], include: { title: { only: [:text] } })
  end

  def show
    render json: @activity.as_json(methods: [:hashid, :color, :sentiment], include: { title: { only: [:text] } })
  end

  def create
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
    
    # Создать активность с найденным title и текущим пользователем
    activity_data = activity_params.except(:description, :color, :sentiment)
    @activity = Activity.new(activity_data.merge(title: title, user: current_user))
    
    if @activity.save
      render json: @activity.as_json(methods: [:hashid, :color, :sentiment], include: { title: { only: [:text] } }), status: :created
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
      
      # Обновить активность с новым title
      activity_data = activity_params.except(:description, :color, :sentiment)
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
      
      # Обновить только остальные поля
      @activity.assign_attributes(activity_params.except(:description, :color, :sentiment))
    end
    
    if @activity.save
      render json: @activity.as_json(methods: [:hashid, :color, :sentiment], include: { title: { only: [:text] } })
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
    @current_activity = current_user.activities.where(end_time: nil).first
    render json: @current_activity&.as_json(methods: [:hashid, :color, :sentiment], include: { title: { only: [:text] } })
  end

  # Остановить текущую активную задачу
  def stop_current
    @current_activity = current_user.activities.where(end_time: nil).first
    
    if @current_activity
      @current_activity.update(end_time: Time.current)
      render json: @current_activity.as_json(methods: [:hashid, :color, :sentiment], include: { title: { only: [:text] } })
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
    @activities = current_user.activities.order(:start_time)
    render json: @activities.as_json(methods: [:hashid, :color, :sentiment], include: { title: { only: [:text] } })
  end

  private

  def set_activity
    @activity = current_user.activities.find(params[:id])
  end

  def activity_params
    params.require(:activity).permit(:description, :start_time, :end_time, :color, :comment, :sentiment)
  end
end