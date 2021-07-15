module Transfers
  module Handlers
    class GoalAndCounterparty < Base
      def account
        @account ||=
          if from.is_a? Subaccount
            from.account
          elsif to.is_a? Subaccount
            to.account
          end
      end

      def counterparty
        @counterparty ||=
          if from.is_a?(Counterparty)
            from
          elsif to.is_a?(Counterparty)
            to
          end
      end

      def counterparty_token
        counterparty.external_key_for(client: account.bank_client)&.token
      end

      def validate_transfer
        if transfer.processed_at.present?
          raise Transfers::ProcessingError.new(
                  "Transfer #{transfer.id} has already been processed"
                )
        end

        unless from.class.to_s.in?(%w[Counterparty Subaccount Goal])
          cancel!(msg: 'invalid from_type')
          raise Transfers::ProcessingError.new(
                  "'from' must be a Goal, Subaccount or a Counterparty"
                )
        end

        unless to.class.to_s.in?(%w[Counterparty Subaccount Goal])
          cancel!(msg: 'invalid to_type')
          raise Transfers::ProcessingError.new(
                  "'to' must be a Goal, Subaccount or a Counterparty"
                )
        end

        unless account
          cancel!(msg: 'could not locate account')
          raise Transfers::ProcessingError.new(
                  "Transfer #{transfer.id} could not locate the account to use"
                )
        end

        if account.demo?
          cancel!(msg: 'demo accounts cannot transfer funds')
          raise Transfers::ProcessingError.new(
                  'Demo accounts cannot transfer funds'
                )
        end
      end

      def process
        validate_transfer
        validate_counterparty
        transfer.update(status: 'submitting')
        handle_response(
          transfer.vault_client.ach_api.create(
            params: create_params,
            idempotency_key: transfer.idempotency_key
          )
        )
        ht = HiddenTemple::Ach.new(transfer: transfer)
        if ht.online?
          ht.create
          transfer.update(status: 'sent')
        end
        transfer
      end

      def validate_counterparty
        unless counterparty && counterparty_token.present?
          cancel!(msg: 'counterparty not registered with TP')
          msg =
            "Counterparty #{
              counterparty&.id
            } must be registered in TP to process Transfer #{transfer.id}"
          ErrorLog.create(
            location:
              'Transfers::Handlers::GoalAndCounterparty#validate_counterparty',
            message: msg,
            source: transfer
          )
          raise Transfers::ProcessingError.new(msg)
        end
      end

      def handle_response(response)
        if response.success? && response.data.id
          transfer.update(
            status: response.data.status,
            tp_id: response.data.id,
            processed_at: Time.now.utc
          )
        else
          if response.status == 202
            SlackNotifier.send(
              "[ZJC] Transfer ##{
                transfer.id
              } processing returned idempotency check. Please notify Kevin to reconcile.",
              eng: ENV['SERVER_ENV'] != 'production'
            )
          elsif response.status == 500
            ErrorLog.create(
              location:
                'Transfers::Handlers::GoalAndCounterparty#handle_response',
              message: 'ACH could not be submitted',
              data: response,
              source: transfer
            )
            raise Transfers::ProcessingError.new(
                    "ACH could not be submitted - #{response.to_h}"
                  )
          else
            ErrorLog.create(
              location:
                'Transfers::Handlers::GoalAndCounterparty#handle_response',
              message: 'ACH could not be submitted, will retry',
              data: response,
              source: transfer
            )

            # re-enqueue b/c of a potential timeout
            raise Transfers::WillRetryProcessingError.new('enqueue for retry')
          end
        end
      end

      def create_params
        if from.is_a? Subaccount
          {
            account_id: account.tp_id,
            amount: amount_in_dollars,
            counterparty_id: counterparty_token,
            sec_code: Transfer::DEFAULT_SEC_CODE,
            service: service,
            direction: transfer.direction
          }
        elsif to.is_a? Subaccount
          {
            account_id: account.tp_id,
            amount: amount_in_dollars,
            counterparty_id: counterparty_token,
            sec_code: Transfer::DEFAULT_SEC_CODE,
            service: service,
            direction: transfer.direction
          }
        end
      end
    end
  end
end
