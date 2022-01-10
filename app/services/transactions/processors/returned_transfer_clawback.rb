module Transactions
  module Processors
    class ReturnedTransferClawback
      attr_reader :tx

      def initialize(tx:)
        @tx = tx
      end

      def process
        return false if tx.transfer_id.present?
        unless tx.original_name.downcase.include?(
                 ::Transactions::Enricher::RETURNED_TRANSFER_MATCHER
               )
          return false
        end
        category =
          tx.account.users.first.categories.find_by(
            name: Enricher::TRANSFER_CAT_NAME
          )
        tx.update(category_id: category.id) if category
        return false unless matched_transfer

        tx
          .update(transfer_id: matched_transfer&.id)
          .tap do |success|
            if success
              Fraud::SubmitTransferTransactionJob.perform_later(
                transaction_id: tx.id,
                chargeback: true
              )
            end
          end
      end

      def matched_transfer
        ::Transfer
          .where(
            creator_id: tx.account.user_ids,
            status: 'returned',
            amount_in_cents: tx.amount_in_cents.abs
          )
          .where.not(tp_id: nil)
          .select { |xfer| xfer.trans.length == 1 }
          .first
      end
    end
  end
end
