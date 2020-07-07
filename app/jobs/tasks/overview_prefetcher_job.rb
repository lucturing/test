module Tasks
  class OverviewPrefetcherJob < ActiveJob::Base
    queue_as :urgent

    def perform(id:)
      user = User.find_by(id: id)

      OverviewPrefetcher.new(user: user).process if user
    end
  end
end
