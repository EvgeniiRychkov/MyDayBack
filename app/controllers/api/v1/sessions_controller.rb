class Api::V1::SessionsController < ApplicationController
  
  def create
    user = User.find_by(email: params[:user][:email])
    if user&.valid_password?(params[:user][:password])
      sign_in(user)
      render json: { 
        user: { 
          id: user.hashid, 
          email: user.email 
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
