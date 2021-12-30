module Maintenance
  class JanuaryDowntimeStartedJob < ActiveJob::Base
    queue_as :low

    def perform(account_id: nil)
      if account_id
        a = Account.find_by(id: account_id)
        return unless a
        title = '⚠️ Alert: Scheduled Maintenance'
        a.users.map do |user|
          Alert.create(
            user: user,
            event: 'maintenance',
            title: title,
            subtitle:
              'We are undergoing maintenance for the next 3 hours. During this time your balances will be delayed and cards will have limited availability.',
            expires_at: 3.hours.from_now
          )
          PushNotifications::Creator.new(
            user: user,
            title: title,
            body:
              'We are undergoing maintenance for the next 3 hours. Tap for more info.',
            event: 'maintenance',
            meta: {}
          ).create
        end
      else
        Account
          .not_closed
          .not_pending_closure
          .fbo
          .pluck(:id)
          .map { |id| JanuaryDowntimeStartedJob.perform_later(account_id: id) }
      end
    end
  end
end
