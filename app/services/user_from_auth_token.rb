require 'auth_token'

class UserFromAuthToken
  Error = Class.new(RuntimeError)
  TokenExpired = Class.new(Error)

  attr_accessor :token, :user, :expired

  def initialize(token)
    @token = token
    @user = user_from_auth_token(token)
  end

  def user_from_auth_token(token)
    return PfmUser.find_by(email: token)&.user if Rails.env.test?
    auth_token = AuthToken.verify(token)
    @expired = auth_token.expired?
    PfmUser.find_by(id: auth_token.payload[:pfm_user_id])&.user if auth_token.valid?
  end

  def expired?
    expired
  end
end
