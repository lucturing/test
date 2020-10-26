module Activity
  module Users
    class Created < Activity::Base
      FUNDING_ALERT_EVENT = 'onboarding_fund_account'

      def process
        user.create_profile unless user.profile

        unless Alert.exists?(user_id: user.id, event: FUNDING_ALERT_EVENT)
          Alert.create(
            user: user,
            title: 'Welcome to better banking.',
            subtitle: 'Fund your account so we can ship your cards.',
            event: FUNDING_ALERT_EVENT
          )
        end
      end

      def process_async
        process # no need for async
      end
    end
  end
end
