module Categories
  class FrequentlyUsedUpdaterJob < ActiveJob::Base
    queue_as :low

    def perform(team_id: nil)
      if team_id
        FrequentlyUsedUpdater.new(team: Team.find(team_id)).process
      else
        FrequentlyUsedUpdater.enqueue_all
      end
    end
  end
end
