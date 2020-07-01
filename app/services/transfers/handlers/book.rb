module Transfers
  module Handlers
    class Book < Base
      def validate_transfer
        unless from_has_funds
          raise InsufficientGoalFundsError.new(
                  "Balance of #{from.class.to_s} #{
                    from.id
                  } must be greater than or equal to #{
                    '%.2f' % (amount_in_cents.to_f / 100)
                  }"
                )
        end
        unless from.can_transfer_to?(to)
          raise FailedTransferError.new(
                  "#{from.class} #{from.id} and #{to.class} #{
                    to.id
                  } cannot transfer"
                )
        end
      end

      # For Goal -> Checking: adjust goal ledger for the debit, the credit is auto-available from reducing savings goals
      # For Checking -> Goal: adjust goal ledger for the credit, the debit is auto-tracked from increasing savings goals
      def process
        validate_transfer
        debit_from if from.is_a?(Goal)
        credit_to if to.is_a?(Goal)
        transfer.update(status: 'sent', processed_at: Time.now.utc)
        transfer
      end

      def from_has_funds
        if from.is_a?(Account)
          Accounts::BalancePresenter.new(account: from).checking_balance >=
            amount_in_cents
        elsif from.is_a?(Goal)
          from.balance_in_cents >= amount_in_cents
        else
          false
        end
      end

      def debit_from
        return nil unless from.is_a? Goal
        return @debit_from if @debit_from
        @debit_from =
          from.goal_ledger_items.create(
            debit_amount_in_cents: amount_in_cents,
            source: transfer,
            ending_balance_in_cents: from.balance_in_cents - amount_in_cents
          )
        unless debit_from.persisted?
          raise FailedTransferError.new(
                  "#{from.class} #{from.id} was unable to be transferred from"
                )
        end
        debit_from
      end

      def credit_to
        return nil unless to.is_a? Goal
        return @credit_to if @credit_to
        @credit_to =
          to.goal_ledger_items.create(
            credit_amount_in_cents: amount_in_cents,
            source: transfer,
            ending_balance_in_cents: to.balance_in_cents + amount_in_cents
          )
        unless credit_to.persisted?
          debit_from.destroy if debit_from&.persisted?
          raise FailedTransferError.new(
                  "#{to.class} #{to.id} was unable to be transferred to"
                )
        end
        credit_to
      end
    end
  end
end
