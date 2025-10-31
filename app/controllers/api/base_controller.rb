class Api::BaseController < ApplicationController
  skip_before_action :verify_authenticity_token
  respond_to :json
  
  # Добавляем аутентификацию по умолчанию для всех API контроллеров
  before_action :authenticate_user!
  
  # Переопределяем метод Devise для возврата JSON вместо редиректа
  def authenticate_user!
    unless user_signed_in?
      render json: { error: 'You need to sign in or sign up before continuing.' }, status: :unauthorized
    end
  end
end
