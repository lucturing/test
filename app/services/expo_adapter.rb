class ExpoAdapter
  def deliver(
    token:,
    title:,
    body:,
    message_type:,
    data: {},
    priority: 'default',
    rollup: nil
  )
    return false if should_gate_check? && !whitelisted?(token)
    args = {
      to: token,
      title: deliverable_title(title),
      body: body,
      priority: priority,
      data:
        data.merge(
          type: message_type,
          title: deliverable_title(title),
          body: body
        )
    }
    if data.with_indifferent_access['badge_count']
      args[:badge] = data.with_indifferent_access['badge_count']
    end

    handler = handle_delivery_and_log(args: args, rollup: rollup)

    successful = handler.present? && handler.errors.blank?
    log_analytics(rollup) if successful && rollup
    successful
  end

  def deliverable_title(title)
    if ENV['SERVER_ENV'].in?(%w[staging preprod development])
      "[#{ENV['SERVER_ENV'].upcase.first(3)}] #{title}"
    else
      title
    end
  end

  def client
    @client ||= Exponent::Push::Client.new
  end

  def log_analytics(rollup)
    AnalyticsEvent.create(
      reportable_identity_id: rollup.user.reportable_identity.id,
      name: 'push-notification-sent',
      user: rollup.user,
      data: {
        type: rollup.event
      },
      target: 'mixpanel',
      source: 'ignore'
    )
  end

  private

  def handle_delivery_and_log(args:, rollup: nil)
    client
      .send_messages([args])
      .tap do |handler|
        if handler.errors?
          handler.errors.each do |error|
            case error
            when Exponent::Push::InvalidCredentialsError
              raise error if ENV['SERVER_ENV'] == 'production'
            when Exponent::Push::DeviceNotRegisteredError
              PushNotificationLog.create(
                payload: args,
                response: {
                  exception: error,
                  action: 'deactivating token'
                },
                token: args[:to],
                push_rollup_id: rollup&.id
              )
            when JSON::ParserError
              PushNotificationLog.create(
                payload: args,
                response: {
                  exception: error,
                  action: 'none'
                },
                token: args[:to],
                push_rollup_id: rollup&.id
              )
            when Exponent::Push::UnknownError
              PushNotificationLog.create(
                payload: args,
                response: {
                  exception: error,
                  action: 'none'
                },
                token: args[:to],
                push_rollup_id: rollup&.id
              )
              response = handler.response.try(:body) || handler.response
              if ENV['SERVER_ENV'] != 'development'
                Raven.capture_message(error, extra: response, level: :debug)
              end
            else
              Raven.capture_message(error) if ENV['SERVER_ENV'] != 'development'
            end
          end
        else
          body = handler.response.body || { error: 'no_response' }
          body_json =
            begin
              JSON.parse(body).dig('data')
            rescue TypeError, JSON::ParserError
              body
            end

          PushNotificationLog.create(
            payload: args,
            response: body_json,
            token: args[:to],
            push_rollup_id: rollup&.id
          )
        end

        handler.invalid_push_tokens.each do |token|
          DeviceToken.find_by(token: token)&.deactivate!
        end
      end
  rescue Exponent::Push::UnknownError => err
    PushNotificationLog.create(
      payload: args,
      response: {
        exception: err,
        action: 'none'
      },
      token: args[:to],
      push_rollup_id: rollup&.id
    )
    nil
  end

  def should_gate_check?
    ENV['SERVER_ENV'] != 'production'
  end

  def whitelisted?(token)
    device_token = DeviceToken.where(token: token).first
    return false unless device_token
    device_token.user.team_member?
  end
end
