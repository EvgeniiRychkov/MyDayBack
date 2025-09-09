class Api::V1::UsersController < ApplicationController
  # Публичный доступ без аутентификации
  skip_before_action :authenticate_user!, only: [:public]

  def public
    # Ищем пользователя по ID
    user = User.find_by(id: params[:id])
    
    if user.nil?
      render json: { error: 'User not found' }, status: :not_found
      return
    end

    # Возвращаем только публичную информацию о пользователе
    render json: {
      id: user.id,
      username: user.email.split('@')[0],
      email: user.email,
      displayName: user.email.split('@')[0].capitalize,
      joinDate: user.created_at.strftime('%Y-%m-%d'),
      totalActivities: user.activities.count
    }
  end
end
