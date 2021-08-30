module Activity
  module FboMigration
    class FirstOptInReminder < Activity::Base
      include ApplicationHelper

      EVENT = 'first_opt_in_reminder'

      def process
        return false if miser_account.blank? || opted_in?

        PushNotifications::Creator.new(
          user: user,
          title: '🦾 Lemme upgrade you.',
          body:
            'Our accounts are getting fancier features! Opt in before Sept 24 to continue using Zeta.',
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
        fbo_pending_migration&.opt_in_complete? || false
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
