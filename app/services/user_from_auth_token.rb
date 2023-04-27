require 'auth_token'

class UserFromAuthToken
  Error = Class.new(RuntimeError)
  TokenExpired = Class.new(Error)

  attr_accessor :token, :expired

  def initialize(token)
    @token = token
  end

  def auth_token
    @auth_token ||= AuthToken.verify(token)
  end

  def payload
    auth_token.payload || {}
  end

  def user
    return User.find_by(email: token)&.user if Rails.env.test?
    @expired = auth_token.expired?
    if auth_token.valid? && (payload[:id] || payload[:pfm_user_id])
      if payload[:id]
        User.find_by(identity_id: payload[:id])
      elsif payload[:pfm_user_id]
        User.find_by(pfm_user_id: payload[:pfm_user_id])
      else
        nil
      end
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
