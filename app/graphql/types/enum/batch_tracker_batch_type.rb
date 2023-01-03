module Types
  module Enum
    class BatchTrackerBatchType < Base
      graphql_name 'BatchTrackerBatchType'
      description 'the batch type being queried'

      BatchTracker::BATCH_TYPES.map { |t| value t }
    end
  end
end
