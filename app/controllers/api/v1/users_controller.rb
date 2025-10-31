class Api::V1::UsersController < Api::BaseController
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

  # Получить текущего пользователя
  def me
    render json: {
      id: current_user.id,
      email: current_user.email,
      notes: current_user.notes
    }
  end

  # Обновить заметки
  def update_notes
    if current_user.update(notes: params[:notes])
      render json: {
        id: current_user.id,
        email: current_user.email,
        notes: current_user.notes
      }
    else
      render json: { errors: current_user.errors.full_messages }, status: :unprocessable_entity
    end
  end
end
