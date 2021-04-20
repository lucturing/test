module Activity
  module Users
    class LoginSucceeded < Activity::Base
      EVENT = 'user_login_succeeded'

      def process
        return unless user.present?
        user.reset_login_failures
      end

      def process_async
        process # no need for async
      end
    end
  end
end
