class Api::V1::UsersController < Api::BaseController
  # Публичный доступ без аутентификации
  skip_before_action :authenticate_user!, only: [:public]
  before_action :set_user, only: [:public, :share_settings]

  def public
    if @user.nil?
      render json: { error: 'User not found' }, status: :not_found
      return
    end

    unless sharing_enabled_for?(@user)
      render json: { error: 'Sharing is disabled for this user' }, status: :forbidden
      return
    end

    # Возвращаем только публичную информацию о пользователе
    render json: {
      id: @user.id,
      username: @user.email.split('@')[0],
      email: @user.email,
      displayName: @user.email.split('@')[0].capitalize,
      joinDate: @user.created_at.strftime('%Y-%m-%d'),
      totalActivities: @user.activities.count
    }
  end

  # Получить текущего пользователя
  def me
    render json: user_payload(current_user)
  end

  # Обновить заметки
  def update_notes
    if current_user.update(notes: params[:notes])
      render json: user_payload(current_user)
    else
      render json: { errors: current_user.errors.full_messages }, status: :unprocessable_entity
    end
  end

  # Обновить настройки шаринга
  def share_settings
    if @user.nil?
      render json: { error: 'User not found' }, status: :not_found
      return
    end

    unless @user == current_user
      render json: { error: 'You are not allowed to update this user' }, status: :forbidden
      return
    end

    if @user.update(share_enabled: ActiveModel::Type::Boolean.new.cast(params[:share_enabled]))
      render json: user_payload(@user)
    else
      render json: { errors: @user.errors.full_messages }, status: :unprocessable_entity
    end
  end

  private

  def set_user
    @user = User.find_by(id: params[:id])
  end

  def sharing_enabled_for?(user)
    user.respond_to?(:share_enabled) && user.share_enabled?
  end

  def user_payload(user)
    {
      id: user.id,
      email: user.email,
      notes: user.notes,
      share_enabled: user.respond_to?(:share_enabled) ? user.share_enabled : false
    }
  end
end
