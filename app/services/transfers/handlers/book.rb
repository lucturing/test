module Transfers
  module Handlers
    class Book < Base
      attr_reader :from_tx, :to_tx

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
        create_trans
        debit_from_goal if from.is_a?(Goal)
        credit_to_goal if to.is_a?(Goal)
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

      def debit_from_goal
        return nil unless from.is_a? Goal
        return @debit_from_goal if @debit_from_goal
        @debit_from_goal =
          from.goal_ledger_items.create(
            debit_amount_in_cents: amount_in_cents,
            source: from_tx,
            ending_balance_in_cents: from.balance_in_cents - amount_in_cents
          )
        unless debit_from_goal.persisted?
          raise FailedTransferError.new(
                  "#{from.class} #{from.id} was unable to be transferred from"
                )
        end
        debit_from_goal
      end

      def credit_to_goal
        return nil unless to.is_a? Goal
        return @credit_to_goal if @credit_to_goal
        @credit_to_goal =
          to.goal_ledger_items.create(
            credit_amount_in_cents: amount_in_cents,
            source: to_tx,
            ending_balance_in_cents: to.balance_in_cents + amount_in_cents
          )
        unless credit_to_goal.persisted?
          debit_from_goal.destroy if debit_from_goal&.persisted?
          raise FailedTransferError.new(
                  "#{to.class} #{to.id} was unable to be transferred to"
                )
        end
        credit_to_goal
      end

      def create_trans
        args = {
          occurred_at: Time.now.utc,
          processed_data_at: Time.now.utc,
          transfer: transfer,
          code: 'book'
        }
        if from.is_a?(Goal) && to.is_a?(Goal)
          args.merge!(
            account: from.creator.accounts.first,
            name: "Transfer from #{from.nickname} to #{to.nickname}",
            description: "Transfer from #{from.nickname} to #{to.nickname}",
            goal: from
          )
        elsif from.is_a?(Account) && to.is_a?(Goal)
          args.merge!(
            account: from,
            name: "Transfer from #{from.name} to #{to.nickname}",
            description: "Transfer from #{from.name} to #{to.nickname}",
            goal: to
          )
        elsif from.is_a?(Goal) && to.is_a?(Account)
          args.merge!(
            account: to,
            name: "Transfer from #{from.nickname} to #{to.name}",
            description: "Transfer from #{from.nickname} to #{to.name}",
            goal: from
          )
        end
        @from_tx =
          Tran.create(args.merge(amount_in_cents: amount_in_cents * -1))
        @to_tx = Tran.create(args.merge(amount_in_cents: amount_in_cents))
      end
    end
  end
end
