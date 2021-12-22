module Holidays
  class FundReminderJob < ActiveJob::Base
    attr_reader :account, :slug
    queue_as :low

    VALID_DATES = {
      Date.parse('2021-12-22') => :dec_22,
      Date.parse('2021-12-24') => :dec_24,
      Date.parse('2021-12-28') => :dec_28,
      Date.parse('2021-12-31') => :dec_31,
      Date.parse('2022-01-04') => :jan_4,
      Date.parse('2022-01-10') => :jan_10
    }

    def perform(account_id: nil)
      @slug = VALID_DATES[Date.current]
      return false unless slug

      return enqueue_fund_reminders if account_id.blank?

      @account = Account.find_by(id: account_id)
      create_activity_events
    end

    def create_activity_events
      account.users.each do |user|
        ActivityEvent.create(
          user: user,
          event: Activity::Holidays::FundReminder::EVENT,
          meta: {
            account_id: account.id,
            date_slug: slug
          }
        )
      end
    end

    def enqueue_fund_reminders
      Account
        .not_demo
        .needs_funding
        .includes(:users)
        .where('created_at < ?', 15.days.ago)
        .find_each do |account|
          next if account.users.blank?

          timezone = account.users.first.formatted_timezone
          Holidays::FundReminderJob
            .set(
              wait_until:
                DateTime.parse(
                  "#{Date.current} 11:00:00 #{
                    timezone || 'Pacific Time (US & Canada)'
                  }"
                )
            )
            .perform_later(account_id: account.id)
        end
    end
  end
end
