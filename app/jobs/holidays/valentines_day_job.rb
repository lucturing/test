module Holidays
  class ValentinesDayJob < ActiveJob::Base
    queue_as :low

    def perform
      return false unless Time.now.utc.month == 2 && Time.now.utc.day == 14
      Account.includes(:users).find_each do |account|
        account.users.map do |user|
          ActivityEvent.create(
            user: user, event: Activity::Holidays::ValentinesDay::EVENT
          )
        end
      end
    end
  end
end
