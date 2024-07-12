module Resolvers
  class BatchIsEligible < BaseResolver
    argument :date, GraphQL::Types::ISO8601Date, required: true
    argument :batch_type, Types::Enum::BatchTrackerBatchType, required: false
    argument :from_id, ID, required: false
    argument :from_type, String, required: false
    argument :to_id, ID, required: false
    argument :to_type, String, required: false

    type Boolean, null: true

    def resolve(
      date:,
      batch_type: BatchTracker::STANDARD_TRANSFER_KEY,
      from_id: nil,
      from_type: nil,
      to_id: nil,
      to_type: nil
    )
      pseudo =
        if from_type && from_id && to_type && to_id
          ::Transfer.new(
            from_type: from_type,
            from_id: from_id,
            to_type: to_type,
            to_id: to_id
          )
        else
          nil
        end

      return true if pseudo&.to&.is_a?(::Counterparty) && pseudo.to.astra?
      return true if pseudo&.from&.is_a?(::Counterparty) && pseudo.from.astra?

      lookup =
        if pseudo&.from && pseudo&.involved_account
          auto_sameday =
            pseudo.from.is_a?(::Counterparty) && pseudo.from.ach? &&
              pseudo.involved_account.is_vip?
          auto_sameday ? BatchTracker::SAMEDAY_TRANSFER_KEY : batch_type
        else
          batch_type
        end

      !BatchTracker.processed?(batch_type: lookup, date: date)
    end
  end
end
