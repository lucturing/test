module Activity
  module AccountApplications
    module ManualReview
      class DocumentationNeeded < Activity::Base
        EVENT = 'manual_review_documentation_needed'

        def push_part
          meta['push_part']
        end

        def process
          return unless user&.push_partner_alerts.present?

          title = '🚨 Action Required: Account Status Pending'
          body =
            "We're reviewing your application but still need more info from #partner#. Perhaps a gentle nudge? 😉"

          PushNotifications::Creator.new(
            user: user,
            title: title,
            body: body,
            event: EVENT,
            no_rollup: true,
            meta: {
              grouping: 'overview'
            },
            priority: 'high'
          ).create
        end
      end
    end
  end
end
