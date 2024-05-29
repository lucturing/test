module Activity
  module Companions
    class Added < Activity::Base
      include ApplicationHelper
      EVENT = 'companion_added'

      def process
        # send alert unless user is host user
        unless user.id == companion.host_user_id
          Alert.create(
            user: user,
            title:
              "🚀 #{companion.legal_name} was added to #{account.team.name}",
            subtitle:
              "#{companion.host_user.first_name} added a new companion card to the account.",
            event: EVENT,
            team: account.team,
            meta: meta
          )
        end
        CompanionMailer.companion_added(
          user: user,
          account_id: account.id,
          companion: companion
        ).deliver_later
      end

      def process_async
        process
      end

      private

      def companion
        @companion ||= Companion.find(meta['companion_id'])
      end

      def account
        @account ||= Account.find(meta['account_id'])
      end
    end
  end
end
