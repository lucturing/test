module Transactions
  module Handlers
    class Creator < Base
      attr_reader :data, :account, :tx

      def initialize(data:, account:)
        @data = OpenStruct.new(data)
        @account = account
      end

      def create_params
        @create_params ||=
          Presenters::BaseParamsFromTp
            .new
            .format(data: data, bank_client: account.bank_client)
            .merge(
              account: account,
              transfer_id: matched_transfer&.id,
              goal_id: goal&.id,
              check_deposit_id: matched_check&.id,
              bill_payment_id: matched_bill_payment&.id,
              card_event_id: matched_card_event&.id,
              owner_id: owner_id
            )
      end

      def process
        return false if create_params[:amount_in_cents] == 0
        @tx = Tran.create(create_params)

        post_process if tx&.persisted?
        tx
      end

      def post_process
        if tx.transfer_id
          Transfers::Disburser.new(tx: tx).process
        elsif tx.bill_payment_id && tx.goal_id
          GoalAdjuster.new(tx: tx, goal: tx.goal).apply
        elsif tx.check_deposit_id
          CheckDeposits::Disburser.new(tx: tx).process
        end

        matched_bill_payment&.update(transaction_appeared_at: tx.occurred_at)
      end
    end
  end
end
