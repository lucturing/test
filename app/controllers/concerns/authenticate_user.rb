require 'auth_token'

module AuthenticateUser
  Error = Class.new(RuntimeError)
  InvalidHeader = Class.new(Error)

  extend ActiveSupport::Concern

  included do
    @current_user = nil
    @pfm_user = nil
  end

  def current_user
    @current_user
  end

  def authenticate!
    if auth_header.blank? || auth_header == 'null' || auth_token == 'null'
      @current_user = nil
      @pfm_user = nil
      return true
    end

    raise InvalidHeader.new 'invalid header' unless auth_token.present?

    @pfm_user = UserFromAuthToken.new(auth_token)
    @current_user = @pfm_user.user
    !@pfm_user.expired?
  end

  private

  def auth_header
    @auth_header ||= request_auth_header || websocket_auth_header || request_auth_param
  end

  def auth_token
    @auth_token ||= (auth_header || '').split(' ')[1].tap do |t|
      raise InvalidHeader.new 'missing token' if t.nil?
    end
  end

  def request_auth_header
    request.headers['Authorization']
  end

  def request_auth_param
    "Bearer #{request.params['t']}"
  end

  def websocket_auth_header
    header_array = request.headers[:HTTP_SEC_WEBSOCKET_PROTOCOL].split(',')
    header_array[header_array.length-1]
  end
end
