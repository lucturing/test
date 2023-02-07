require 'auth_token'

class AdminFromAuthToken
  Error = Class.new(RuntimeError)
  TokenExpired = Class.new(Error)

  attr_accessor :token, :admin, :expired

  def initialize(token)
    @token = token
    @admin = admin_from_auth_token(token)
  end

  def admin_from_auth_token(token)
    return Admin.find_by(email: token) if Rails.env.test?
    auth_token = AdminAuthToken.verify(token)
    @expired = auth_token.expired?
    if auth_token.payload && auth_token.payload[:admin_id] && auth_token.valid?
      admin = Admin.find_by(id: auth_token.payload[:admin_id])
      admin&.locked_at ? nil : admin
    end
  end

  def expired?
    expired
  end
end
