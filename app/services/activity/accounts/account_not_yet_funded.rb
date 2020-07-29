module Activity
  module Accounts
    class AccountNotYetFunded < Activity::Base
      include ApplicationHelper

      EVENT = 'account_not_yet_funded'

      def process
        if user.device_tokens.active.present?
          PushNotifications::Creator.new(
            user: user,
            title: 'Fund your account',
            body: 'Tap here to get started funding your Zeta account',
            event: EVENT,
            meta: meta.merge(grouping: 'overview')
          ).create
        else
          already_received =
            user.email_logs.where(
              mailer_class: 'AccountMailer', mailer: 'fund_account'
            ).exists?
          unless already_received?
            AccountMailer.fund_account(user: user).deliver
          end
        end
      end

      def process_async
        process
      end
    end
  end
end
