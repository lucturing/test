module Transfers
  module Handlers
    class GoalTransfer
      attr_reader :network_transfer

      delegate :source, :target, :amount_in_cents, to: :network_transfer

      def initialize(network_transfer:)
        @network_transfer = network_transfer
      end

      def process
        unless source_has_funds
          raise InsufficientGoalFundsError.new(
                  "Balance of Goal #{
                    source.id
                  } must be greater than or equal to #{amount_in_cents}"
                )
        end
        unless source.can_transfer_to?(target)
          raise FailedTransferError.new(
                  "Goal #{source.id} and Goal #{target.id} cannot transfer"
                )
        end
        source_debit = debit_source_goal
        unless source_debit.persisted?
          raise FailedTransferError.new(
                  "Goal #{source.id} was unable to be transferred from"
                )
        end
        target_credit = credit_target_goal
        unless target_credit.persisted?
          source_debit.destroy
          raise FailedTransferError.new(
                  "Goal #{target.id} was unable to be transferred to"
                )
        end
        network_transfer.update(status: 'posted')
      end

      def source_has_funds
        source.balance_in_cents >= amount_in_cents
      end

      def debit_source_goal
        @debit_source_goal ||=
          source.goal_ledger_items.create(
            debit_amount_in_cents: amount_in_cents,
            source: network_transfer,
            ending_balance_in_cents: source.balance_in_cents - amount_in_cents
          )
      end

      def credit_target_goal
        @credit_target_goal ||=
          target.goal_ledger_items.create(
            credit_amount_in_cents: amount_in_cents,
            source: network_transfer,
            ending_balance_in_cents: target.balance_in_cents + amount_in_cents
          )
      end
    end
  end
end
