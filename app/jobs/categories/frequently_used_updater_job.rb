module Categories
  class FrequentlyUsedUpdaterJob < ActiveJob::Base
    queue_as :low

    def perform(relationship_id: nil)
      if relationship_id
        FrequentlyUsedUpdater.new(
          relationship: Relationship.find(relationship_id)
        ).process
      else
        FrequentlyUsedUpdater.enqueue_all
      end
    end
  end
end
