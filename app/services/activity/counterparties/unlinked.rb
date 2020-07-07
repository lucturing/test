module Activity
  module Counterparties
    class Unlinked < Activity::Base
      include ApplicationHelper

      EVENT = 'counterparty_unlinked'

      def counterparty
        @counterparty ||= user.counterparties.find_by(id: meta['id'])
      end

      def process
        return false if counterparty.nil? || counterparty.linked
        PushNotifications::Creator.new(
          user: user,
          title: "Your #{counterparty.name} account is unlinked",
          body: 'Tap to relink',
          event: EVENT,
          meta: meta.merge(grouping: 'counterparties')
        ).create
      end

      def process_async
        process
      end
    end
  end
end
