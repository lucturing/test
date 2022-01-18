module Limits
  module Velocities
    # MRDC is mobile remote check deposit capture - checks digitally submitted for deposit
    class Mrdc < Base
      TYPE_KEY = 'mrdc'

      def validate_amount(amount_in_cents:, process_on:)
        internal_validate_amount(
          amount_in_cents: amount_in_cents,
          process_on: process_on,
          limit_type: TYPE_KEY
        )
      end

      def records(range:)
        CheckDeposit
          .where(
            account: account,
            created_at: range.first.beginning_of_day..range.last.end_of_day
          )
          .not_errored
          .where.not(id: ignored_object_ids)
      end
    end
  end
end
