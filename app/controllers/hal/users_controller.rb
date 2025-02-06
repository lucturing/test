class Hal::UsersController < Hal::BaseController
  before_action :require_phone_number,
                except: %i[validate_ssn voicemail_received]
  before_action :require_current_user,
                except: %i[validate_ssn voicemail_received]

  def first_name
    render status: 200, json: { first_name: current_user.first_name }
  end

  def send_app_link
    Sms::AppLink.new(user: current_user).deliver

    render status: 200, json: { ok: true }
  end

  def team_name
    team = current_user.accounts.fbo.not_closed.first&.team

    render status: 200, json: { team_name: team.name }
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
  rescue StandardError
    render status: 403, json: { error: 'Birthdate must be present and valid' }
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
    has_miser = current_user.accounts.miser.not_closed.present?

    render status: 200, json: { has_miser: }
  end

  def voicemail_received
    server_env = ENV.fetch('SERVER_ENV', 'development')
    title = 'New voicemail received'
    data = params.to_unsafe_h
    recording_url = data['RecordingUrl']
    recorded_at =
      data['RecordingStartTime'] ? Time.parse(data['RecordingStartTime']) : nil
    duration = data['RecordingDuration']

    WebhookRecord.create(source: 'twilio.voicemail_received', params: data)

    SlackNotifier.send(
      title,
      blocks: [
        { type: 'header', text: { type: 'plain_text', text: title } },
        {
          type: 'section',
          text: {
            type: 'mrkdwn',
            text: "<#{recording_url}|🎧: Recording (#{duration}s)>"
          }
        },
        {
          type: 'context',
          elements: [
            {
              type: 'plain_text',
              text:
                "Recorded at: #{recorded_at.in_time_zone('America/New_York').strftime('%b %d %Y at %H:%M %Z')}"
            }
          ]
        }
      ],
      eng: server_env != 'production'
    )

    if server_env == 'production'
      Canary::Escalations::Cx.notify(summary: title, data:)
    else
      Canary::Escalations::Sre.notify(title, data:)
    end
    render status: 200, json: { ok: true }
  end
end
