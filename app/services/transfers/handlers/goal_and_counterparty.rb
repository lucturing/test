module Transfers
  module Handlers
    class GoalAndCounterparty < Base
      def account
        @account ||=
          if from.is_a? Goal
            from.users.first.accounts.first
          elsif to.is_a? Goal
            to.users.first.accounts.first
          end
      end

      def validate_transfer
        if transfer.processed_at.present?
          raise Transfers::ProcessingError.new(
                  "Transfer #{transfer.id} has already been processed"
                )
        end

        unless from.class.to_s.in?(%w[Counterparty Goal])
          transfer.update(
            error_message: 'invalid from_type',
            canceled_at: Time.now.utc,
            canceled_by_user: false
          )
          raise Transfers::ProcessingError.new(
                  "'from' must be an Goal or a Counterparty"
                )
        end

        unless to.class.to_s.in?(%w[Counterparty Goal])
          transfer.update(
            error_message: 'invalid to_type',
            canceled_at: Time.now.utc,
            canceled_by_user: false
          )
          raise Transfers::ProcessingError.new(
                  "'to' must be an Goal or a Counterparty"
                )
        end

        unless account
          transfer.update(
            error_message: 'could not locate account',
            canceled_at: Time.now.utc,
            canceled_by_user: false
          )
          raise Transfers::ProcessingError.new(
                  "Transfer #{transfer.id} could not locate the account to use"
                )
        end

        if account.demo?
          transfer.update(
            error_message: 'demo accounts cannot transfer funds',
            canceled_at: Time.now.utc,
            canceled_by_user: false
          )
          raise Transfers::ProcessingError.new(
                  'Demo accounts cannot transfer funds'
                )
        end
      end

      def process
        validate_transfer
        validate_counterparty
        transfer.update(status: 'submitting')
        handle_response(Treasury::Ach.new.create(create_params))
        HiddenTemple::Ach.new(transfer: transfer).create
        transfer
      end

      def validate_counterparty
        cp =
          if from.is_a?(Counterparty)
            from
          elsif to.is_a?(Counterparty)
            to
          end
        unless cp.tp_id.present?
          transfer.update(
            status: 'canceled',
            processed_at: Time.now.utc,
            canceled_by_user: false,
            canceled_at: Time.now.utc,
            error_message: 'counterparty not registered with TP'
          )
          msg =
            "Counterparty #{
              cp&.id
            } must be registered in TP to process Transfer #{transfer.id}"
          ErrorLog.create(
            location:
              'Transfers::Handlers::AccountAndCounterparty#validate_counterparty',
            message: msg,
            source: transfer
          )
          raise Transfers::ProcessingError.new(msg)
        end
      end

      def handle_response(response)
        if response.success?
          transfer.update(
            status: response.data.status,
            tp_id: response.data.id,
            processed_at: Time.now.utc
          )
        else
          raise Transfers::ProcessingError.new(
                  "ACH could not be submitted - #{response.to_h}"
                )
        end
      end

      def create_params
        if from.is_a? Goal
          {
            account_id: account.tp_id,
            amount: amount_in_dollars,
            counterparty_id: to.tp_id,
            sec_code: Transfer::DEFAULT_SEC_CODE,
            service: service,
            direction: transfer.direction
          }
        elsif to.is_a? Goal
          {
            account_id: account.tp_id,
            amount: amount_in_dollars,
            counterparty_id: from.tp_id,
            sec_code: Transfer::DEFAULT_SEC_CODE,
            service: service,
            direction: transfer.direction
          }
        end
      end
    end
  end
end
