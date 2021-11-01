class Hal::BaseController < ApplicationController
  skip_before_action :verify_authenticity_token

  http_basic_authenticate_with name: ENV['IVR_UN'], password: ENV['IVR_PW']

  def require_current_user
    unless current_user
      return(
        render status: 403,
               json: {
                 error: 'Phone number must be present and valid'
               }
      )
    end
  end

  def current_user
    @current_user ||=
      PfmUser.find_by(
        phone_number:
          params[:phone_number].to_s.gsub('+1', '').gsub(' 1', '').to_i
      )&.user
  end

  helper_method :current_user

  def require_phone_number
    Raven.capture_message('in HAL', extra: { phone: params[:phone_number] })
    unless params[:phone_number] &&
             valid_phone(
               params[:phone_number].to_s.gsub('+1', '').gsub(' 1', '')
             )
      return(
        render status: 403,
               json: {
                 error: 'Phone number must be present and valid'
               }
      )
    end
  end

  def valid_phone(num)
    return false if num.to_i.to_s != num
    return false unless num.length == 10
    return false if num[0] == 1
    true
  end
end
