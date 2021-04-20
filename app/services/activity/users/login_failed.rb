module Activity
  module Users
    class LoginFailed < Activity::Base
      EVENT = 'user_login_failed'

      def process
        return unless user.present?
        user.record_failed_login

        AnalyticsEvent.create(
          pfm_identity: user.reportable_identity,
          name: 'login-failed',
          data: {
            failed_login_count: user.failed_login_count,
            login_locked: user.login_locked?,
            login_locked_at: user.login_locked_at,
            first_recent_failed_login_at: user.first_recent_failed_login_at
          },
          source: 'ruby',
          target: 'mixpanel',
          user: user
        )
      end

      def process_async
        process # no need for async
      end
    end
  end
end
