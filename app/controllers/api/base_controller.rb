class Api::BaseController < ApplicationController
  skip_before_action :verify_authenticity_token
  before_action :require_consumer_app
  before_action :require_current_user

  def require_consumer_app
    unless consumer_app
      return(
        render status: 403,
               json: { error: 'Consumer API keys are missing or invalid' }
      )
    end
  end

  def consumer_app
    @consumer_app ||=
      ApiClient.find_by(
        client_id: params[:client_id], secret: params[:client_secret]
      )
  end
  helper_method :consumer_app

  def require_current_user
    unless params[:user_token].present? && current_user
      return(
        render status: 403,
               json: { error: 'User Auth Token must be present and valid' }
      )
    end
  end

  def current_user
    @current_user ||= pfm_user&.user
  end
  helper_method :current_user

  def pfm_user
    return nil unless params[:user_token]
    @pfm_user ||= UserFromAuthToken.new(params[:user_token])
  end
  helper_method :pfm_user
end
