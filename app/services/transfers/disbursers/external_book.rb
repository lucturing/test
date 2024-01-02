module Transfers
  module Disbursers
    class ExternalBook
      attr_reader :tx, :child_tx

      delegate :transfer, :amount_in_cents, to: :tx

      def initialize(tx:)
        @tx = tx
      end

      # for books, we expect to see 2 transactions in our system - one from the host,
      # one from the recipient. One will be a credit, the other will be a debit.
      # Each 'type' should ONLY affect its goal, trust the the inverse transaction will do its.
      # if the from & to are not a subaccount, do do anything.
      # When the credit arrives, credit the goal, which deducts from the goal's host account ATS
      # When the debit arrives, debit the goal, which credits from the goal's host account ATS
      def process
        return false if tx.pending?
        return false unless direction_needs_disbursed? && amount_in_cents != 0
        return false unless target_account && !target_account.closed?
        return false unless target_subaccount&.active?

        @child_tx = Tran.create(child_attributes)
        if child_tx.persisted?
          Transactions::HoldReleaser.new(tx: child_tx).process
        end

        child_tx
      end

      private

      def direction_needs_disbursed?
        if tx.credit?
          transfer.to.is_a?(Subaccount)
        elsif tx.debit?
          transfer.from.is_a?(Subaccount)
        end
      end

      def target_subaccount
        if tx.credit?
          transfer.to
        elsif tx.debit?
          transfer.from
        end
      end

      def target_account
        if tx.credit?
          transfer.to.account
        elsif tx.debit?
          transfer.from.account
        end
      end

      def namer
        @namer ||= Namers::Transfer.new(source: transfer)
      end

      def child_attributes
        {
          name: namer.name,
          subaccount: target_subaccount,
          account: target_account,
          description: namer.description,
          amount_in_cents: amount_in_cents,
          occurred_at: tx.occurred_at,
          display_date: tx.display_date,
          processed_data_at: Time.current,
          code: 'subaccount_disbursement',
          original_category: 'transfer',
          category:
            transfer.account&.team&.new_or_existing_category(
              name: ::Transactions::Enricher::TRANSFER_CAT_NAME
            ),
          pending: true,
          scheduled_settlement_at: Time.current,
          parent: tx,
          transfer_id: tx.transfer_id,
          owner: transfer.creator
        }
      end
    end
  end
end
