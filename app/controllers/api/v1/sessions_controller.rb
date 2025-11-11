class Api::V1::SessionsController < Api::BaseController
  skip_before_action :authenticate_user!, only: [:create]
  
  def create
    user = User.find_by(email: params[:user][:email])
    if user&.valid_password?(params[:user][:password])
      sign_in(user)
      render json: { 
        user: { 
          id: user.id, 
          email: user.email,
          notes: user.notes,
          share_enabled: user.respond_to?(:share_enabled) ? user.share_enabled : false
        }, 
        message: 'Signed in successfully' 
      }
    else
      render json: { error: 'Invalid email or password' }, status: :unauthorized
    end
  end

  def destroy
    sign_out(current_user)
    render json: { message: 'Signed out successfully' }
  end
end
