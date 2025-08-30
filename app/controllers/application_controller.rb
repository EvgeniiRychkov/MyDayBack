class ApplicationController < ActionController::Base
  skip_before_action :verify_authenticity_token
  
  # Enable sessions for Devise
  include ActionController::Cookies
end
