module Tasks
  class DailyRolloverJob < ActiveJob::Base
    queue_as :urgent

    def perform
      Accounts::MonthRolloverJob.perform_later if Date.current.day == 1
    end
  end
end
