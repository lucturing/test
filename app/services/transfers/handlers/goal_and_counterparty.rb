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
        transfer.update(status: 'submitting')
        handle_response(Treasury::Ach.new.create(create_params))
        HiddenTemple::Ach.new(transfer: transfer).create
        transfer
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
