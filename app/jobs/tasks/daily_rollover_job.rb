module Tasks
  class DailyRolloverJob < ActiveJob::Base
    queue_as :urgent

    def perform
      # Account
      #   .where(bank: Bank.where(generate_statements: true))
      #   .pluck(:id)
      #   .map { |id| }
      # OverviewPrefetcher.new(user: user).process if user
    end
  end
end
