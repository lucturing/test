module Transfers
  module Responders
    class Base
      attr_reader :xfer

      delegate :recurring_transfer, to: :xfer

      def initialize(xfer:)
        @xfer = xfer
      end

      def selectively_cancel_recurring
        return false unless recurring_transfer
        destroyer =
          RecurringTransfers::Destroyer.new(
            recurring_transfer: recurring_transfer
          )
        destroyer.process if destroyer.should_cancel_from_failures?
      end
    end
  end
end
