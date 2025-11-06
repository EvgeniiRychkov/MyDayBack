class Api::V1::TestController < ApplicationController
  skip_before_action :authenticate_user!, only: [:index]

  def index
    render json: { 
      status: 'ok', 
      message: 'API is working',
      timestamp: Time.current,
      users_count: User.count,
      activities_count: Activity.count
    }
  end
end







