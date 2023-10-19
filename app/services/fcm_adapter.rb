class FcmAdapter
  class FcmAdapter::UnhandledError < StandardError
  end

  attr_reader :token,
              :title,
              :body,
              :message_type,
              :data,
              :priority,
              :rollup,
              :response

  def initialize(
    token:,
    title:,
    body:,
    message_type:,
    data: {},
    priority: 'default',
    rollup: nil
  )
    @token = token
    @title = title
    @body = body
    @message_type = message_type
    @data = data
    @priority = priority
    @rollup = rollup
  end

  def deliver(bypass_gate_check: false)
    unless bypass_gate_check
      return false if should_gate_check? && !whitelisted?(token)
    end
    begin
      @response = client.send_v1(formatted_params)
    rescue Faraday::SSLError
      return false
    end

    handle_response

    response[:status_code] == 200
  end

  def should_gate_check?
    ENV['SERVER_ENV'] != 'production'
  end

  def whitelisted?(token)
    if rollup&.user
      rollup.user.team_member?
    else
      device_token = DeviceToken.where(token: token).first
      return false unless device_token
      device_token.user.team_member?
    end
  end

  def deliverable_title
    if ENV['SERVER_ENV'].in?(%w[staging preprod development])
      "[#{ENV['SERVER_ENV'].upcase.first(3)}] #{title}"
    else
      title
    end
  end

  def deliverable_data
    formatted_data =
      data.merge(
        type: message_type,
        title: deliverable_title,
        body: body,
        obj_id: data[:id]
      )
    formatted_data.map do |k, v|
      formatted_data[k] =
        if v.is_a?(Array)
          v.join(',')
        elsif v.respond_to?(:keys)
          v.to_json
        else
          v.to_s
        end
    end
    formatted_data
  end

  def formatted_params
    {
      token: token,
      data: deliverable_data,
      notification: {
        title: deliverable_title,
        body: body
      },
      android: {},
      apns: {
        payload: {
          aps: {
            sound: 'default',
            category: "#{Time.current.to_i}"
          }
        }
      },
      fcm_options: {
        analytics_label: 'zjc'
      }
    }
  end

  def client
    @client ||=
      FCM.new(ENV['FCM_API_TOKEN'], credentials_path, ENV['FCM_PROJECT_ID'])
  end

  def credentials_path
    if ENV['SERVER_ENV'] == 'production'
      "#{Rails.root}/creds/zeta-joint-card-firebase-prod.json"
    else
      "#{Rails.root}/creds/zeta-joint-card-firebase-preprod.json"
    end
  end

  def log_analytics
    AnalyticsEvent.create(
      name: 'push-notification-sent',
      user: rollup.user,
      data: {
        type: rollup.event
      },
      target: 'mixpanel',
      source: 'ignore'
    )
  end

  def handle_response
    if response[:status_code] == 200
      # message was sent
      PushNotificationLog.create(
        payload: {
          title: title,
          body: body,
          token: token,
          data: data
        },
        response: response[:body],
        token: token,
        push_rollup_id: rollup&.id
      )
      log_analytics if rollup&.persisted?
    elsif response[:status_code].in?([403, 404]) ||
          (
            response[:status_code] == 400 &&
              response[:message]&.downcase&.include?(
                'registration token is not a valid'
              )
          )
      # device token is deactivated / no longer exists
      PushNotificationLog.create(
        payload: formatted_params,
        response: {
          exception: response[:status_code],
          action: 'deactivating token',
          full: response
        },
        token: formatted_params[:token],
        push_rollup_id: rollup&.id
      )
      DeviceToken.find_by(token: token)&.deactivate!
    elsif response[:status_code] == 503 || response[:status_code] == 502
      # sometimes FCM raises this with service unavailable. cant do much then.
      return
    elsif response[:status_code] == 500
      # FCM is having issues atm
      return
    else
      # raise to sentry cuz i dunno
      Raven.capture_message(
        'FM could not send push notification',
        extra: {
          response: response
        }
      )
    end
  end
end
