class ApplicationController < ActionController::Base
  # Enable sessions for Devise
  include ActionController::Cookies
  
  # Devise authentication
  before_action :authenticate_user!
end
