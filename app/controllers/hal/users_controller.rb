class Hal::UsersController < Hal::BaseController
  before_action :require_phone_number
  before_action :require_current_user

  def first_name
    render status: 200, json: { first_name: current_user.first_name }
  end

  def send_app_link
    Sms::AppLink.new(user: current_user).deliver

    render status: 200, json: { ok: true }
  end
end
