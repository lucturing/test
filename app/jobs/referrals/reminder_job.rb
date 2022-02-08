module Referrals
  class ReminderJob < ActiveJob::Base
    queue_as :low

    FIRST_REMINDER = 20
    SECOND_REMINDER = 40

    def perform(referral_log_id: nil)
      ReferralLog
        .valid
        .not_expired
        .partially_converted
        .where(
          'converted_at::DATE = ? OR converted_at::DATE = ?',
          FIRST_REMINDER.days.ago.to_date,
          SECOND_REMINDER.days.ago.to_date
        )
        .each do |log|
          ActivityEvent.create(
            log
              .referred_account
              .users
              .map { |u| { user: u, meta: { id: log.id } } }
          )
        end
    end
  end
end
