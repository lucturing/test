module Holidays
  class NewYearsJob < ActiveJob::Base
    queue_as :low

    def perform
      return false unless Time.current.month == 1 && Time.current.day == 1
      Account
        .includes(:users)
        .find_each do |account|
          account.users.map do |user|
            ActivityEvent.create(
              user: user,
              event: Activity::Holidays::NewYearsDay::EVENT
            )
          end
        end
    end
  end
end
