module Activity
  module FboMigration
    class ThirdOptInReminder < Activity::Base
      include ApplicationHelper

      EVENT = 'third_opt_in_reminder'

      def process
        return false if miser_account.blank? || opted_in?

        PushNotifications::Creator.new(
          user: user,
          title: '⚠️ Last Chance Notice: Action Needed',
          body:
            'To keep using Zeta Joint Cards - new account opt-in is required by September 24th.',
          event: EVENT,
          meta: meta.merge(grouping: 'overview'),
          no_rollup: true,
          priority: 'high'
        ).create
      end

      def process_async
        process
      end

      private

      def opted_in?
        !user.requires_fbo_opt_in
      end

      def fbo_pending_migration
        FboPendingMigration.find_by(user: user, account: miser_account)
      end

      def miser_account
        @miser_account ||= user.accounts.miser.first
      end
    end
  end
end
