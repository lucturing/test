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
              scheduled_settlement_at: matched_transfer&.scheduled_settlement,
              goal_id: goal&.id,
              check_deposit_id: matched_check&.id,
              card_id: matched_card&.id,
              owner_id: owner_id,
              incoming_ach_datum_id: matched_incoming_ach_datum&.id
            )
      end

      def process
        return false if create_params[:amount_in_cents] == 0
        @tx = Tran.create(create_params)

        if tx.card_events.present?
          tx.update(
            network_recurring_flagged: tx.card_events_flagged_recurring?
          )
        end

        post_process if tx&.persisted?
        tx
      end

      def post_process
        if tx.transfer_id
          Transfers::Disburser.new(tx: tx).process
        elsif tx.bill_payment_id && tx.goal_id
          SubaccountAdjuster.new(tx: tx, goal: tx.goal).apply
        elsif tx.check_deposit_id
          CheckDeposits::Disburser.new(tx: tx).process
        end
      end
    end
  end
end
