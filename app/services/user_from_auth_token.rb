require 'auth_token'

class UserFromAuthToken
  Error = Class.new(RuntimeError)
  TokenExpired = Class.new(Error)

  attr_accessor :token, :user, :expired

  def initialize(token)
    @token = token
    @user = user_from_auth_token(token)
  end

  def auth_token
    @auth_token ||= AuthToken.verify(token)
  end

  def payload
    auth_token.payload || {}
  end

  def user_from_auth_token(token)
    return PfmUser.find_by(email: token)&.user if Rails.env.test?
    @expired = auth_token.expired?
    if auth_token.valid? && payload[:pfm_user_id]
      PfmUser.find_by(id: payload[:pfm_user_id])&.user
    else
      Rails.logger.debug(
        'Auth Token is not valid - please clear your JWT and try logging in.'
      )
      nil
    end
  end

  def expired?
    expired
  end
end
