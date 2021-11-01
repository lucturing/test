class Hal::UsersController < Hal::BaseController
  before_action :require_phone_number, except: :validate_ssn
  before_action :require_current_user, except: :validate_ssn

  def first_name
    render status: 200, json: { first_name: current_user.first_name }
  end

  def send_app_link
    Sms::AppLink.new(user: current_user).deliver

    render status: 200, json: { ok: true }
  end

  def team_name
    primary_team = {}

    current_user.teams.map do |team|
      primary_team = team if team.accounts.first.bank_client == 'fbo'
    end

    render status: 200, json: { team_name: primary_team.name }
  end

  def birthdate_auth
    unless params[:birthdate].present? && params[:birthdate].length == 8
      return(
        render status: 403,
               json: {
                 error: 'Birthdate must be present and valid'
               }
      )
    end

    # wrap with rescue to handle date parse errors

    d = Date.strptime(params[:birthdate], '%m%d%Y')
    unless d == current_user.profile.date_of_birth
      return(
        render status: 403,
               json: {
                 error: 'Birthdate must be present and valid'
               }
      )
    end
    current_user.update(
      ivr_key_1: SecureRandom.hex,
      rotate_ivr_keys_at: 30.minutes.from_now
    )
    render status: 200, json: { ivr_key_1: current_user.ivr_key_1 }
  end

  def validate_ssn
    unless params[:ivr_key_1].present?
      return(
        render status: 403,
               json: {
                 error: 'ivr_key_1 and ssn_last_4 must be present and valid'
               }
      )
    end
    u = User.find_by(ivr_key_1: params[:ivr_key_1])
    if !u.present? || params[:ssn_last_4].to_s != u.profile.ssn_last_4.to_s
      return(
        render status: 403,
               json: {
                 error: 'ivr_key_1 and ssn_last_4 must be present and valid'
               }
      )
    end
    u.update(
      ivr_key_2: SecureRandom.hex,
      rotate_ivr_keys_at: 30.minutes.from_now
    )
    render status: 200, json: { ivr_key_2: u.ivr_key_2 }
  end

  def has_miser_account
    has_miser = false
    current_user.accounts.map do |account|
      has_miser = true if account.bank_client == 'miser'
    end

    render status: 200, json: { has_miser: has_miser }
  end
end
