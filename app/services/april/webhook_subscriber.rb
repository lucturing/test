module April
  class WebhookSubscriber
    ALL_EVENTS = %w[
      application.signup
      application.login
      application.exit
      user.interview.flow.start
      user.interview.flow.finish
      user.interview.section.start
      user.interview.section.finish
      user.data.return_status_changed
      user.data.filing_status_changed
      user.action.data_consent_signed
      user.action.refund_advance_requested
    ]

    def enroll
      ALL_EVENTS.map { |evt| enroll_one(event) }
    end

    def enroll_one(event)
      Vault::Client.new.april_partner_adapter.post(
        resource: '/v2/webhooks/subscription',
        data: {
          'topicName' => event,
          'endpoint' => ENV['APRIL_WEBHOOK_URL']
        }
      )
    end

    def client
      @client ||= Vault::Client.new.april_partner_adapter
    end
  end
end
