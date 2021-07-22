module Transactions
  class HoldReleaser
    class << self
      def enqueue_hold_releases
        Tran
          .where(release_hold_on: Date.today, hold_released_at: nil)
          .pluck(:id)
          .map { |id| HoldReleaserJob.perform_later(id: id) }
      end
    end

    attr_reader :tx, :ledger_item

    delegate :goal, :amount_in_cents, to: :tx

    def initialize(tx:)
      @tx = tx
    end

    def process
      return false unless tx.pending && !tx.hold_released_at

      # Dont adjust if the transaction has already applied, or if the transaction
      # parent has been applied to the goal.
      already_adjusted = goal.ledger_items.where(source: [tx, tx.parent).present?
      if already_adjusted
        tx.destroy
        return false
      end

      amount_in_cents < 0 ? process_debit : process_credit

      tx.update(hold_released_at: Time.now.utc, pending: false) if ledger_item
      tx
    end

    def process_credit
      return false if ledger_item
      @ledger_item =
        goal.ledger_items.create(
          source: tx,
          credit_amount_in_cents: amount_in_cents.abs,
          debit_amount_in_cents: 0,
          ending_balance_in_cents:
            goal.reload.balance_in_cents + amount_in_cents.abs
        )
    end

    def process_debit
      return false if ledger_item
      if amount_in_cents.abs > goal.balance_in_cents
        tx.destroy
        return false
      end

      @ledger_item =
        goal.ledger_items.create(
          source: tx,
          credit_amount_in_cents: 0,
          debit_amount_in_cents: amount_in_cents.abs,
          ending_balance_in_cents: goal.balance_in_cents - amount_in_cents.abs
        )
    end
  end
end
