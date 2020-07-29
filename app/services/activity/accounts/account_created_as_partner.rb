module Activity
  module Accounts
    class AccountCreatedAsPartner < Activity::Base
      EVENT = 'account_created_as_partner'

      def process
        AccountApplicationMailer.approved(user).deliver
        Alert.create(
          user: user,
          title: "Tell #{user.partner.first_name} you're here.",
          subtitle: "Tap here to say 👋",
          event: EVENT,
          expires_at: 5.days.from_now
        )
      end

      def process_async
        process
      end
    end
  end
end