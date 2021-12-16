module PushNotifications
  class ReceiptChecker
    GOOD_STATUS = 'ok'.freeze
    DEACTIVATION_STATUS = 'DeviceNotRegistered'.freeze
    RATE_LIMITED_STATUS = 'MessageRateExceeded'.freeze
    INVALID_CREDENTIALS_STATUS = 'InvalidCredentials'.freeze

    attr_accessor :log

    def initialize(log:)
      @log = log
    end

    def push_id
      @push_id ||= log.response.length == 1 ? log.response[0]['id'] : nil
    end

    def process
      if push_id.nil?
        log.push_rollup.update(status: 'deactivated_token')
        return true
      else
        return false unless response.has_key?('data')
        data = response['data']
        if data.has_key?(push_id)
          status = data[push_id]['status']
          log.push_rollup.update(status: status)
          log.update(receipt: data[push_id])
          handle_token_deactivation(status)
          handle_engineering_escalation(status)
          handle_analytics(status)
        else
          PushNotifications::ReceiptCheckJob
            .set(wait_until: 5.minutes.from_now)
            .perform_later(id: log.id)
        end
      end
    end

    def response
      return nil unless push_id
      @response ||= Expo::Receipt.new(id: push_id).fetch
    end

    def handle_token_deactivation(status)
      return unless status == DEACTIVATION_STATUS
      device_token.deactivate!
    end

    def handle_engineering_escalation(status)
      return unless status == INVALID_CREDENTIALS_STATUS
      SlackNotifier.send(
        'Push Notifications raising INVALID CREDENTIALS - rebuild the mobile apps',
        eng: true
      )
    end

    def device_token
      DeviceToken.where(token: log.token).first
    end

    def handle_analytics(status)
      return unless status == GOOD_STATUS
      AnalyticsEvent.create(
        user_id: log.push_rollup.user.id,
        reportable_identity_id: log.push_rollup.user.reportable_identity&.id,
        name: 'push-notification-received',
        data: {
          type: log.push_rollup.event
        },
        target: 'mixpanel',
        source: 'ignore'
      )
    end
  end
end
