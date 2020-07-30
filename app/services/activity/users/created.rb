module Activity
  module Users
    class Created < Activity::Base
      FUNDING_ALERT_EVENT = 'onboarding_fund_account'

      def process
        user.create_profile unless user.profile

        Alert.create(
          user: user,
          title: 'Fund your account',
          subtitle: 'Add 💰 to your account to get started.',
          event: FUNDING_ALERT_EVENT
        ) unless Alert.exists?(user_id: user.id, event: FUNDING_ALERT_EVENT)

        # No longer doing verify per convo with @jess on 7/29/2020
        # UserMailer.verify(user: user).deliver unless meta['do_not_email']
      end

      def process_async
        process # no need for async
      end
    end
  end
end