module Activity
  module AccountApplications
    module ManualReview
      class DocumentationNeeded < Activity::Base
        EVENT = 'manual_review_documentation_needed'

        def push_part
          meta['push_part']
        end

        def account_application
          @account_application ||=
            user.account_applications.find_by(
              id: meta['account_application_id']
            )
        end

        def title
          if push_part == 'pt_1'
            '🚨 Action Required: Account Status Pending'
          elsif push_part == 'pt_2'
            '🚨 Zeta: Account Info Incomplete'
          elsif push_part == 'pt_3'
            "You're soooo close... 🤏"
          end
        end

        def body
          if push_part == 'pt_1'
            'Your application is being reviewed. Tap for next steps.'
          elsif push_part == 'pt_2'
            "We're reviewing your Zeta application and need a little more info. Tap to read more."
          elsif push_part == 'pt_3'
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

          if push_part == 'pt_3'
            account_application.users.map do |person|
              next if person.id == user.id
              next unless person.push_tokens.present?
              PushNotifications::Creator.new(
                user: person,
                title: '🚨 Action Required: Account Status Pending',
                body:
                  "We're reviewing your application but still need more info from #{user.first_name}. Perhaps a gentle nudge? 😉",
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

        def process_async
          Activity::AsyncProcessJob.perform_later(activity_event_id: id)
        end
      end
    end
  end
end
