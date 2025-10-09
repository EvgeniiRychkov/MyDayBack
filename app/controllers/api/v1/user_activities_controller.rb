class Api::V1::UserActivitiesController < ApplicationController
  # Публичный доступ без аутентификации
  skip_before_action :authenticate_user!, only: [:public]

  def public
    # Находим пользователя по ID
    user = User.find_by(id: params[:user_id])
    
    if user.nil?
      render json: { error: 'User not found' }, status: :not_found
      return
    end

    # Находим активность по ID
    activity_id = params[:id].to_i
    
    # Ищем активности пользователя с таким title_id
    activities = user.activities
      .joins(:title)
      .where(titles: { id: activity_id })
      .includes(:title)
      .order(:start_time)

    if activities.empty?
      render json: { error: 'Activity not found' }, status: :not_found
      return
    end

    # Получаем информацию об активности
    first_activity = activities.first
    total_duration = activities.sum { |a| a.end_time ? (a.end_time - a.start_time) : 0 }
    last_activity_date = activities.maximum(:start_time)

    # Форматируем данные для ответа
    activity_data = {
      title: first_activity.title.text,
      color: first_activity.title.color_for_user(user),
      sentiment: first_activity.title.sentiment_for_user(user),
      goal_time: first_activity.title.goal_time_for_user(user),
      description: first_activity.title.text,
      total_duration: format_duration(total_duration),
      last_activity: last_activity_date ? "#{((Time.current - last_activity_date) / 1.day).round} days ago" : 'No recent activity'
    }

    # Форматируем активности для календаря
    formatted_activities = activities.map do |activity|
      {
        id: activity.id,
        title: { text: activity.title.text },
        description: activity.title.text,
        start_time: activity.start_time.iso8601,
        end_time: activity.end_time&.iso8601,
        color: activity.title.color_for_user(user),
        sentiment: activity.title.sentiment_for_user(user),
        comment: activity.comment
      }
    end

    render json: {
      activity: activity_data,
      activities: formatted_activities
    }
  end

  private

  def format_duration(milliseconds)
    total_minutes = (milliseconds / 1000 / 60).round
    hours = total_minutes / 60
    minutes = total_minutes % 60

    if hours > 0
      "#{hours}h #{minutes}m"
    else
      "#{minutes}m"
    end
  end
end
