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
      return(
        current_user.id.to_s == channel_name.gsub('private-fundingOptions-', '')
      )
    end
    if channel_name.include?('private-accountUpdate')
      return(
        user_can_access_account?(
          channel_name.gsub('private-accountUpdate-', '')
        )
      )
    end

    if channel_name.include?('private-household')
      return(
        user_can_access_household?(channel_name.gsub('private-household-', ''))
      )
    end

    if channel_name.include?('private-teamFeatures')
      return user_on_team?(channel_name.gsub('private-teamFeatures-', ''))
    end

    if channel_name.include?('private-conversations')
      return(
        current_user.id.to_s == channel_name.gsub('private-conversations-', '')
      )
    end

    if channel_name.include?('private-conversation-')
      convo =
        Conversation.find_by(id: channel_name.gsub('private-conversation-', ''))
      return false unless convo
      return convo.users.map(&:id).include?(current_user.id)
    end

    if channel_name.include?('private-comingUp-')
      return current_user.id.to_s == channel_name.gsub('private-comingUp-', '')
    end

    if channel_name.include?('private-tax-filings-')
      return(
        current_user.id.to_s == channel_name.gsub('private-tax-filings-', '')
      )
    end

    if channel_name.include?('private-user-events-')
      return(
        current_user.id.to_s == channel_name.gsub('private-user-events-', '')
      )
    end

    return false
  end

  def user_can_access_account?(account_id)
    current_user.accounts.pluck(:id).map(&:to_s).include?(account_id)
  end

  def user_can_access_household?(household_id)
    current_user.households.pluck(:id).include?(household_id.to_i)
  end

  def user_on_team?(team_id)
    team = Team.find_by(id: team_id)
    return false unless team
    team.members.map(&:id).include?(current_user.id)
  end
end
