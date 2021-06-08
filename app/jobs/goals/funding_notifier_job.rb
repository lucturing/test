module Goals
  class FundingNotifierJob < ActiveJob::Base
    queue_as :low

    def perform(id:)
      goal = Subaccount.find_by(id: id)
      return unless goal

      FundingNotifier.new(goal: goal).process
    end
  end
end
