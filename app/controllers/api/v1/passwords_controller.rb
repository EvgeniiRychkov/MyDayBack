class Api::V1::PasswordsController < Api::BaseController
  skip_before_action :authenticate_user!, only: [:create]
  
  def create
    user = User.find_by(email: params[:user][:email])
    if user
      user.send_reset_password_instructions
      render json: { message: 'Password reset instructions sent to your email' }
    else
      render json: { error: 'Email not found' }, status: :not_found
    end
  end

  def update
    user = User.reset_password_by_token(params[:user])
    if user.errors.empty?
      render json: { message: 'Password updated successfully' }
    else
      render json: { error: user.errors.full_messages.join(', ') }, status: :unprocessable_entity
    end
  end
end
