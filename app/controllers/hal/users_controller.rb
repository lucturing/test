class Hal::UsersController < Hal::BaseController
  before_action :require_phone_number

  def first_name
    user = PfmUser.find_by(phone_number: params[:phone_number].to_i)&.user

    unless user
      return(
        render status: 403,
               json: { error: 'Phone number must be present and valid' }
      )
    end

    render status: 200, json: { first_name: user.first_name }
  end
end
