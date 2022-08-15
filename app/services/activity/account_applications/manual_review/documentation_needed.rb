module Activity
  module AccountApplications
    module ManualReview
      class DocumentationNeeded < Activity::Base
        EVENT = 'manual_review_documentation_needed'

        def push_part
          meta['push_part']
        end

        def title
          if push_part == 2
            '🚨 Action Required: Account Status Pending'
          elsif push_part == 5
            '🚨 Zeta: Account Info Incomplete'
          elsif push_part == 7
            'You’re soooo close…. 🤏'
          end
        end

        def body
          if push_part == 2
            'Your application is being reviewed. Tap for next steps.'
          elsif push_part == 5
            "We're reviewing your Zeta application and need a little more info. Tap to read more."
          elsif push_part == 7
            'We need your help to finish processing your Zeta application.'
          end
        end

        def process
          return unless user&.push_tokens.present?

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
