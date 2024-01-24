class Api::BaseController < ApplicationController
  skip_before_action :verify_authenticity_token
  before_action :require_api_client
  before_action :require_current_user

  def require_api_client
    unless api_client
      return(
        render status: 403, json: { error: 'API keys are missing or invalid' }
      )
    end
  end

  def api_client
    @api_client ||=
      if params[:client_id]
        ApiClient.find_by(
          client_id: params[:client_id],
          client_secret: params[:client_secret]
        )
      elsif request.headers['Authorization']
        client_id, client_secret =
          Base64
            .decode64(request.headers['Authorization'].gsub('Bearer ', ''))
            .split(':')
        if client_id && client_secret
          ApiClient.find_by(client_id: client_id, client_secret: client_secret)
        end
      end
  end
  helper_method :api_client

  def require_current_user
    unless current_user
      SystemLog.create(
        context: 'info',
        event: 'invalid_api_params',
        message: 'Request for /api occurred with invalid params',
        data: params
      )
      return(
        render status: 403,
               json: {
                 error: 'User Auth Token must be present and valid'
               }
      )
    end
  end

  def current_user
    @current_user ||= UserFromAuthToken.new(params[:user_token])&.user
  end
  helper_method :current_user
end
