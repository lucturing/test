module Canary
  module Escalations
    class Cx
      class << self
        def enabled?
          ENV['CX_PD_KEY'].present?
        end
        def notify(severity: 'critical', summary:, data: {})
          return true unless enabled?

          client.trigger(
            summary: summary,
            severity: severity,
            timestamp: Time.current,
            custom_details: data,
            source: 'JC Platform'
          )
        rescue Net::HTTPServerException => e
          Escalations::Slack.notify(
            "PagerDuty Failed Receipt: #{summary}",
            channel: :cx
          )
        end

        def client
          Pagerduty.build(integration_key: ENV['CX_PD_KEY'], api_version: 2)
        end
      end
    end
  end
end
