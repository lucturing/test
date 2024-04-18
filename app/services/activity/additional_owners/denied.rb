module Activity
  module AdditionalOwners
    class Denied < Activity::Base
      EVENT = 'additional_owner_denied'

      def account_app
        @account_app ||= AccountApplication.find_by(id: meta['id'])
      end

      def needs_sre?
        account_app.users.select { |u| u.accounts.open.present? }.present?
      end

      def process
        if needs_sre?
          ErrorLog.create(
            location: "#{self.class}#process",
            source: account_app,
            message: 'Additional Owner Application Rejected',
            escalation: ErrorLog::SRE_ESCALATION
          )
        end

        return if account_app.skip_notifications?
        account_app.users.map do |u|
          AccountApplicationMailer.rejected_additional_owner(user: u).deliver
        end
      end

      def process_async
        process
      end
    end
  end
end
