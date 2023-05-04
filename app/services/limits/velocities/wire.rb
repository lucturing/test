module Limits
  module Velocities
    # Wires are funds going over fedwire from Zeta to a recipient
    class Wire < Base
      def validate_amount(amount_in_cents:, process_on:)
        if process_on <= Date.current
          validate_sufficient_balance(amount_in_cents: amount_in_cents)
        end
        internal_validate_amount(
          amount_in_cents: amount_in_cents,
          process_on: process_on,
          limit_type: LimitRestriction::WIRE_KEY
        )
      end

      def records(range:)
        Transfer
          .where(
            account: account,
            process_on: range,
            limit_type: LimitRestriction::WIRE_KEY
          )
          .not_canceled
          .not_errored
          .where.not(id: ignored_object_ids)
      end
    end
  end
end
