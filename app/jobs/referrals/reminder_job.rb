module Referrals
  class ReminderJob < ActiveJob::Base
    queue_as :low

    FIRST_REMINDER = 20
    SECOND_REMINDER = 40

    def perform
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
          next unless log.referral_link&.owner&.is_a?(User)

          ActivityEvent.create(
            log
              .referred_account
              .users
              .map do |u|
                {
                  event: Activity::Referrals::ReferredReminder::EVENT,
                  user: u,
                  meta: {
                    id: log.id
                  }
                }
              end
          )
        end
    end
  end
end
