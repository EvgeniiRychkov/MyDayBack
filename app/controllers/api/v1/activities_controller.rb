class Api::V1::ActivitiesController < Api::BaseController
  # before_action :authenticate_user!
  before_action :set_activity, only: [:show, :update, :destroy]

  def index
    start_date = params[:start_date] ? Date.parse(params[:start_date]) : Date.current.beginning_of_week
    end_date = params[:end_date] ? Date.parse(params[:end_date]) : start_date.end_of_week
    
    # Показываем активности, которые начались или закончились в указанном диапазоне
    @activities = Activity.where(
      'start_time >= ? AND start_time <= ? OR end_time >= ? AND end_time <= ? OR start_time <= ? AND end_time >= ?',
      start_date.beginning_of_day,
      end_date.end_of_day,
      start_date.beginning_of_day,
      end_date.end_of_day,
      start_date.beginning_of_day,
      end_date.end_of_day
    ).order(:start_time)
    
    render json: @activities.as_json(methods: [:hashid, :color], include: { title: { only: [:text] } })
  end

  def show
    render json: @activity.as_json(methods: [:hashid, :color], include: { title: { only: [:text] } })
  end

  def create
    # Найти или создать title
    title = Title.find_or_create_by_text(activity_params[:description])
    
    # Получить или создать пользователя по умолчанию
    user = User.first_or_create(email: 'default@example.com') do |u|
      u.password = 'password123'
      u.password_confirmation = 'password123'
    end
    
    # Установить цвет для title и пользователя
    if activity_params[:color]
      title.set_color_for_user(user, activity_params[:color])
    end
    
    # Создать активность с найденным title и пользователем
    activity_data = activity_params.except(:description, :color)
    @activity = Activity.new(activity_data.merge(title: title, user: user))
    
    if @activity.save
      render json: @activity.as_json(methods: [:hashid, :color], include: { title: { only: [:text] } }), status: :created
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
      
      # Обновить активность с новым title
      activity_data = activity_params.except(:description, :color)
      @activity.assign_attributes(activity_data.merge(title: new_title))
    else
      # Обновить цвет для текущего title
      if activity_params[:color]
        @activity.title.set_color_for_user(@activity.user, activity_params[:color])
      end
      
      # Обновить только остальные поля
      @activity.assign_attributes(activity_params.except(:description, :color))
    end
    
    if @activity.save
      render json: @activity.as_json(methods: [:hashid, :color], include: { title: { only: [:text] } })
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
    @current_activity = Activity.where(end_time: nil).first
    render json: @current_activity&.as_json(methods: [:hashid, :color], include: { title: { only: [:text] } })
  end

  # Остановить текущую активную задачу
  def stop_current
    @current_activity = Activity.where(end_time: nil).first
    
    if @current_activity
      @current_activity.update(end_time: Time.current)
      render json: @current_activity.as_json(methods: [:hashid, :color], include: { title: { only: [:text] } })
    else
      render json: { error: 'No active activity found' }, status: :not_found
    end
  end
  
  # Получить все titles
  def titles
    @titles = Title.order(:description)
    render json: @titles.as_json(methods: [:hashid])
  end

  private

  def set_activity
    @activity = Activity.find(params[:id])
  end

  def activity_params
    params.require(:activity).permit(:description, :start_time, :end_time, :color)
  end
end
