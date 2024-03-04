module Namers
  module Transfers
    class Base
      include ApplicationHelper
      attr_reader :transfer, :tx

      DIRECTIONS = {
        incoming: :incoming,
        outgoing: :outgoing,
        internal: :internal
      }.with_indifferent_access

      delegate :to,
               :amount_in_cents,
               :source,
               :root_adjustment,
               :account_direction,
               :status,
               :from,
               :from_account,
               :to_account,
               :external_book?,
               to: :transfer

      def initialize(transfer:, tx: nil)
        @transfer = transfer
        @tx = tx
      end

      def transfer_direction
        if transfer.internal_book?
          DIRECTIONS[:internal]
        elsif account_direction == 'debit'
          DIRECTIONS[:outgoing]
        elsif account_direction == 'credit'
          DIRECTIONS[:incoming]
        end
      end

      def has_owner_overlap?
        return false unless to_account.present? && from_account.present?

        (to_account.user_ids & from_account.user_ids).length > 0
      end
    end
  end
end
