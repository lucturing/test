module Transfers
  module Handlers
    class Ach < CounterpartyBase
      include Transfers::ProcessingHelpers::Counterparty

      def process
        validate_transfer
        validate_counterparty_balance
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

      def handle_response(response)
        if response.success? && response.data.id
          transfer.update(
            status: response.data.status,
            tp_id: response.data.id,
            processed_at: Time.current
          )
        else
          if response.status == 202
            SlackNotifier.send(
              "[ZJC] Transfer ##{
                transfer.id
              } processing returned idempotency check. Please notify Kevin to reconcile.",
              eng: true
            )
          elsif response.status == 500
            ErrorLog.create(
              location: 'Transfers::Handlers::Ach#handle_response',
              message: 'ACH could not be submitted',
              data: response,
              source: transfer
            )
            raise Transfers::ProcessingError.new(
                    "ACH could not be submitted - #{response.to_h}"
                  )
          elsif response.status == 403 &&
                response.data&.error&.downcase&.include?(
                  'ach matches the counterparty'
                )
            cancel!(msg: "Transfers can't be from and to the same account")
            raise Transfers::ProcessingError.new('ACH could not be submitted')
          else
            ErrorLog.create(
              location: 'Transfers::Handlers::Ach#handle_response',
              message: 'ACH could not be submitted - will retry',
              data: response,
              source: transfer
            )

            # re-enqueue b/c of a potential timeout
            raise Transfers::WillRetryProcessingError.new('enqueue for retry')
          end
        end
      end

      def create_params
        {
          account_id: account.tp_id,
          amount: amount_in_dollars,
          counterparty_id: counterparty_token,
          direction: transfer.direction,
          sec_code: Transfer::DEFAULT_SEC_CODE,
          service: service
        }
      end
    end
  end
end
