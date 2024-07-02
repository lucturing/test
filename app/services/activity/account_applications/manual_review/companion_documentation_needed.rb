module Activity
  module AccountApplications
    module ManualReview
      class CompanionDocumentationNeeded < Activity::Base
        EVENT = 'companion_manual_review_documentation_needed'

        def push_part
          meta['push_part']
        end

        def account_application
          @account_application ||=
            user.account_applications.find_by(
              id: meta['account_application_id']
            )
        end

        def companion
          @companion ||= account_application.person_applications.first.user
        end

        def account
          @account ||= account_application.result_account
        end

        def title
          '🚨 Action Required: Companion Status Pending'
        end

        def body
          "We're reviewing #{companion.first_name.possessive} Companion card application and need a little more info. Tap to read more."
        end

        def process
          Alert.create(
            user:,
            title:,
            subtitle: body,
            event: EVENT,
            meta: meta.merge(account_id: account.id)
          )
        end

        def process_async
          Activity::AsyncProcessJob.perform_later(activity_event_id: id)
        end
      end
    end
  end
end
