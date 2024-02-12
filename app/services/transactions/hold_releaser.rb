module Transactions
  class HoldReleaser
    class << self
      def enqueue_hold_releases
        ids =
          Tran
            .where(hold_released_at: nil)
            .where('scheduled_settlement_at <= ?', Time.current)
            .pluck(:id)

        ids.map { |id| HoldReleaserJob.perform_later(id: id) }
      end
    end

    attr_reader :tx, :ledger_item

    delegate :subaccount, :amount_in_cents, to: :tx

    def initialize(tx:)
      @tx = tx
    end

    def adjuster
      @adjuster ||= SubaccountAdjuster.new(tx: tx, subaccount: subaccount)
    end

    def eligible_for_release
      if tx.debit? && amount_in_cents.abs > subaccount.balance_in_cents
        false
      else
        # Dont adjust if the transaction has already applied, or if the transaction
        # parent has been applied to the subaccount.
        subaccount.ledger_items.reload.where(source: [tx, tx.parent]).empty?
      end
    end

    def process
      handle_release
    rescue RedisMutex::LockError
      # if it locks out, means it already got processed.
      true
    end

    def handle_release
      RedisMutex.with_lock("HoldReleaser.#{tx.id}") do
        unless subaccount
          tx.update(hold_released_at: Time.current, pending: false)
          return
        end

        return if !tx.pending? || tx.hold_released_at

        unless eligible_for_release
          tx.update(
            archived_at: Time.current,
            archived_reason: 'Ineligible for funds release',
            scheduled_settlement_at: nil
          )
          return
        end

        unless ledger_item
          if subaccount && subaccount.active?
            @ledger_item =
              tx.credit? ? adjuster.apply_credit : adjuster.apply_debit
          else
            tx.update(
              archived_at: Time.current,
              archived_reason:
                'Target subaccount archived before hold was released',
              scheduled_settlement_at: nil
            )
            ErrorLog.create(
              source: tx,
              location: "#{self.class}#process",
              data: {
                id: tx.id,
                goal_id: subaccount.id
              },
              message:
                'Subaccount Held transaction due for hold release but goal is nil or inactive'
            )
          end
        end

        if ledger_item
          tx.update(hold_released_at: Time.current, pending: false)
        else
          ErrorLog.create(
            source: tx,
            location: "#{self.class}#process",
            data: {
              id: tx.id,
              goal_id: subaccount.id
            },
            message:
              'Funds release on a debit transaction could not be applied to goal'
          )
        end
      end
    end
  end
end
