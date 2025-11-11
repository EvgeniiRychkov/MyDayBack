class Api::V1::PublicActivitiesController < Api::BaseController
  # Публичный доступ без аутентификации
  skip_before_action :authenticate_user!

  def index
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

    # Получаем все активности пользователя
    activities = user.activities
      .includes(:title)
      .where.not(end_time: nil)
      .order(start_time: :desc)
    
    # Форматируем активности
    formatted_activities = activities.map do |activity|
      {
        id: activity.id,
        title: { text: activity.title&.text || activity.description },
        description: activity.title&.text || activity.description,
        start_time: activity.start_time.iso8601,
        end_time: activity.end_time&.iso8601,
        color: activity.color,
        sentiment: activity.sentiment,
        comment: activity.comment
      }
    end
    
    render json: formatted_activities
  end

  private
end


