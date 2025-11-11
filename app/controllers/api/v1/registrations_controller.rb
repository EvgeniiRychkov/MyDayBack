class Api::V1::RegistrationsController < Api::BaseController
  skip_before_action :authenticate_user!, only: [:create]
  
  def create
    user = User.new(user_params)
    if user.save
      sign_in(user)
      render json: { 
        user: { 
          id: user.hashid, 
          email: user.email,
          notes: user.notes,
          share_enabled: user.respond_to?(:share_enabled) ? user.share_enabled : false
        }, 
        message: 'User created successfully' 
      }, status: :created
    else
      render json: { errors: user.errors.full_messages }, status: :unprocessable_entity
    end
  end

  private

  def user_params
    params.require(:user).permit(:email, :password, :password_confirmation)
  end
end
