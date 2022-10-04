class Api::PusherController < Api::BaseController
  skip_before_action :require_api_client
  skip_before_action :require_current_user

  def auth
    unless params[:channel_name] && params[:socket_id]
      return render json: { ok: false }, status: '403'
    end

    if current_user
      if authorize_channel?(params[:channel_name])
        client = PusherClient.new.client
        response =
          client.authenticate(params[:channel_name], params[:socket_id])
        render json: response
      else
        render json: { auth: nil }, status: '403'
      end
    else
      render json: { auth: nil }, status: '403'
    end
  end

  def authorize_channel?(channel_name)
    if channel_name.include?('private-fundingOptions')
      user_id = channel_name.gsub('private-fundingOptions-', '')
      return true if current_user.id.to_s == user_id
    elsif channel_name.include?('private-accountUpdate')
      account_id = channel_name.gsub('private-accountUpdate-', '')
      if current_user.accounts.pluck(:id).map(&:to_s).include?(account_id)
        return true
      end
    end

    return false
  end
end
