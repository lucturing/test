module Transactions
  class HoldReleaser
    class << self
      def enqueue_hold_releases
        ids =
          Tran
          .where(hold_released_at: nil)
          .where('scheduled_settlement_at <= ?', Time.current)
          .pluck(:id)

        ids.map { |id| HoldReleaserJob.perform_later(id:) }
      end
    end

    attr_reader :tx

    delegate :subaccount, :amount_in_cents, to: :tx

    def initialize(tx:)
      @tx = tx
    end

    def editor
      @editor ||= Editor.new(tx:)
    end

    def eligible_for_release
      if tx.debit? && amount_in_cents.abs > subaccount.balance_in_cents
        return false
      end

      # Dont adjust if the transaction has already applied, or if the transaction
      # parent has been applied to the subaccount.
      subaccount.ledger_items.reload.where(source: [tx, tx.parent]).empty?
    end

    def process
      handle_release
    rescue RedisMutex::LockError
      # if it locks out, means it already got processed.
      true
    end

    def handle_release
      # lock this on a per-account basis to prevent multi-subaccount release
      # race conditions.
      RedisMutex.with_lock("HoldReleaser.#{tx.account_id}") do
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

        unless subaccount&.active?
          tx.update(
            archived_at: Time.current,
            archived_reason:
              'Target subaccount archived before hold was released',
            scheduled_settlement_at: nil
          )
          return false
        end

        if editor.apply_to_subaccount(
          subaccount:,
          bypass_association_check: true,
          allow_partial: true
        )
          if tx.reload.subaccount_id != subaccount.id
            ErrorLog.create(
              source: tx,
              location: "#{self.class}#process",
              data: {
                id: tx.id,
                subaccount_id: subaccount.id,
                editor_errors: editor.errors
              },
              message:
                'Transaction was not assigned to the correct subaccount'
            )
          end
          tx.update(hold_released_at: Time.current, pending: false)
        else
          ErrorLog.create(
            source: tx,
            location: "#{self.class}#process",
            data: {
              id: tx.id,
              goal_id: subaccount.id,
              editor_errors: editor.errors
            },
            message:
              'Funds release on a transaction could not be applied to goal'
          )
        end
      end
    end
  end
end
