class Api::V1::RegistrationsController < ApplicationController
  
  def create
    user = User.new(user_params)
    if user.save
      sign_in(user)
      render json: { 
        user: { 
          id: user.hashid, 
          email: user.email 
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
