module Resolvers
  class BatchIsEligible < BaseResolver
    argument :date, GraphQL::Types::ISO8601Date, required: true
    argument :batch_type, Types::Enum::BatchTrackerBatchType, required: false
    type Boolean, null: true

    def resolve(date:, batch_type: BatchTracker::STANDARD_TRANSFER_KEY)
      !BatchTracker.processed?(batch_type: batch_type, date: date)
    end
  end
end
