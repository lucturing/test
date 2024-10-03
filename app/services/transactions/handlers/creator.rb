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
          .format(data:, bank_client: account.bank_client)
          .merge(
            account:,
            transfer_id: matched_transfer&.id,
            scheduled_settlement_at: matched_transfer&.scheduled_settlement,
            goal_id: goal&.id,
            check_deposit_id: matched_check&.id,
            card_id: matched_card&.id,
            owner:,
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
          Transfers::Disburser.new(tx:).process
        elsif tx.bill_payment_id && tx.goal_id
          Transactions::Editor.new(tx:).apply_to_subaccount(
            subaccount: tx.goal, allow_partial: true
          )
        elsif tx.check_deposit_id
          CheckDeposits::Disburser.new(tx:).process
        end
      end
    end
  end
end
