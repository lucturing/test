module Activity
  module Accounts
    class Denied < Activity::Base
      EVENT = 'account_denied'

      def account_app
        @account_app ||= AccountApplication.find_by(id: meta['id'])
      end

      def process
        if account_app
          AnalyticsEvent.create(
            pfm_identity: user.reportable_identity,
            name: 'application-submitted',
            data: { response: 'fail' },
            source: 'ruby',
            target: 'mixpanel'
          )

          reason =
            account_app.kyc_status.dig(
              'kyc_person_status',
              "#{user.tp_id}",
              'reason'
            )

          if reason == Treasury::Apply::EQUIFAX_DECLINE
            AccountApplicationMailer.equifax_rejected(user).deliver
          elsif reason == Treasury::Apply::OTHER_DECLINE
            AccountApplicationMailer.invalid_id_rejected(user).deliver
          else
            AccountApplicationMailer.rejected(user).deliver
          end
        else
          AccountApplicationMailer.rejected(user).deliver
        end
      end

      def process_async
        process
      end
    end
  end
end
