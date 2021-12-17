module Holidays
  class FundReminderJob < ActiveJob::Base
    queue_as :low

    VALID_DATES = {
      Date.parse('2021-12-22') => :dec_22,
      Date.parse('2021-12-24') => :dec_24,
      Date.parse('2021-12-28') => :dec_28,
      Date.parse('2021-12-30') => :dec_30,
      Date.parse('2022-01-04') => :jan_4,
      Date.parse('2022-01-10') => :jan_10
    }

    def perform
      slug = VALID_DATES[Date.current]
      return false unless slug

      Account
        .not_demo
        .needs_funding
        .includes(:users)
        .find_each do |account|
          account.users.map do |user|
            ActivityEvent.create(
              user: user,
              event: Activity::Holidays::FundReminder::EVENT,
              metadata: {
                account_id: account.id,
                date_slug: slug
              }
            )
          end
        end
    end
  end
end
