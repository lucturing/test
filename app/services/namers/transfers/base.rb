module Namers
  module Transfers
    class Base
      attr_reader :transfer, :tx

      DIRECTIONS = {
        incoming: :incoming,
        outgoing: :outgoing,
        internal: :internal
      }.with_indifferent_access

      delegate :to, :amount_in_cents, :source, :root_adjustment, to: :transfer

      def initialize(transfer:, tx: nil)
        @transfer = transfer
        @tx = tx
      end

      def transfer_direction
        return nil unless source.is_a?(Transfer)
        if internal_book?
          DIRECTIONS[:internal]
        elsif account_direction == 'debit'
          DIRECTIONS[:outgoing]
        elsif account_direction == 'credit'
          DIRECTIONS[:incoming]
        end
      end
    end
  end
end
