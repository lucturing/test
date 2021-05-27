class ExpoAdapter
  def deliver(
    token:, title:, body:, type:, data: {}, priority: 'default', rollup: nil
  )
    return false if should_gate_check? && !whitelisted?(token)
    args = {
      to: token,
      title: deliverable_title(title),
      body: body,
      priority: priority,
      data: data.merge(type: type, title: deliverable_title(title), body: body)
    }
    if data && data.with_indifferent_access['badge_count']
      args[:badge] = data.with_indifferent_access['badge_count']
    end

    response = handle_delivery_and_log(args: args, rollup: rollup)
    single_response = response[0] || {}
    successful = single_response['status'] == 'ok'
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
      data: { type: rollup.event },
      target: 'mixpanel',
      source: 'ignore'
    )
  end

  private

  def handle_delivery_and_log(args:, rollup: nil)
    begin
      response = client.publish([args])
    rescue JSON::ParserError, Exponent::Push::UnknownError => e # Expo gateway times out, we get a 502.
      response = { exception: e, action: 'none' }
    rescue Exponent::Push::DeviceNotRegisteredError => e
      response = { exception: e, action: 'deactivating token' }
      device_token = DeviceToken.find_by(token: args[:to])&.deactivate!
    rescue Exponent::Push::InvalidCredentialsError => e
      raise e if ENV['SERVER_ENV'] == 'production'
    end

    log =
      PushNotificationLog.create(
        payload: args,
        response: response || { error: 'no_response' },
        token: args[:to],
        push_rollup_id: rollup&.id
      )
    response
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
