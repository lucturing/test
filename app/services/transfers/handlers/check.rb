module Transfers
  module Handlers
    class Check < Base
      def process
        validate_transfer
        validate_counterparty
        transfer.update(status: 'submitting')
        charge_fees
        handle_response(
          transfer.vault_client.check_api.create(
            params: create_params,
            idempotency_key: transfer.idempotency_key
          )
        )
        ht = HiddenTemple::Check.new(transfer: transfer)
        if ht.online?
          ht.create
          transfer.update(status: 'sent')
        end

        transfer
      end

      def create_params
        {
          account_id: account.tp_id,
          amount: amount_in_dollars,
          recipient: {
            name: counterparty.name_on_account,
            address: counterparty.address.to_hash
          },
          memo: transfer.memo&.first(Transfer::MEMO_LIMIT),
          message:
            "#{transfer.notes&.first(Transfer::NOTES_LIMIT - 8)}(#{transfer.idempotency_key.last(6)})"
        }
      end

      private

      alias counterparty to

      def account
        @account ||=
          if from.is_a?(Account)
            from
          elsif from.is_a?(Subaccount)
            from.account
          end
      end

      def validate_transfer
        if transfer.processed_at.present?
          raise Transfers::ProcessingError.new(
                  "Transfer #{transfer.id} has already been processed"
                )
        end

        unless from.is_a?(Account) || from.is_a?(Subaccount)
          cancel!(msg: 'invalid from_type')
          raise Transfers::ProcessingError.new(
                  "'from' must be an Account or Subaccount"
                )
        end

        unless to.is_a?(Counterparty)
          cancel!(msg: 'invalid to_type')
          raise Transfers::ProcessingError.new(
                  "'to' must be a Counterparty with a payment_method of 'check'"
                )
        end

        transfer_and_fee_amount_in_cents =
          if transfer.fee_eligible?
            amount_in_cents + Fee::FEES[Fee::CHECK_ISSUE_KEY]
          else
            amount_in_cents
          end

        unless account.last_current_balance >= transfer_and_fee_amount_in_cents
          cancel!(msg: 'insufficient funds')
          raise(
            Transfers::ProcessingError,
            "Cannot send Check Transfer #{transfer.id}; account does not have sufficient funds"
          )
        end

        if account.demo?
          cancel!(msg: 'demo accounts cannot transfer funds')
          raise Transfers::ProcessingError.new(
                  'Demo accounts cannot transfer funds'
                )
        end
      end

      def validate_counterparty
        unless counterparty.check?
          cancel!(msg: 'invalid destination payment_method')
          raise(
            Transfers::ProcessingError,
            "Cannot send Check Transfer #{transfer.id} to #{counterparty.payment_method} Counterparty"
          )
        end
      end

      def handle_response(response)
        if response.success? && response.data.id
          transfer.update(
            status: response.data.status,
            tp_id: response.data.id,
            check_number: response.data.check_number, # likely null at this point (until status moves to sent)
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
              location: "#{self.class.name}#handle_response",
              message: 'Check could not be submitted',
              data: response,
              source: transfer
            )
            raise Transfers::ProcessingError.new(
                    "Check could not be submitted - #{response.to_h}"
                  )
          else
            ErrorLog.create(
              location: "#{self.class.name}#handle_response",
              message: 'Check could not be submitted - will retry',
              data: response,
              source: transfer
            )

            # re-enqueue b/c of a potential timeout
            raise Transfers::WillRetryProcessingError.new('enqueue for retry')
          end
        end
      end

      def charge_fees
        return unless transfer.fee_eligible?

        charger =
          InternalAdjustments::ChargeCreator.new(
            source: transfer,
            creator: Admin.system_account
          )
        ia = charger.process
        if charger.errors.present?
          ErrorLog.create(
            location: "#{self.class.name}#charge_fee",
            message: 'Check failed to charge fee',
            data: charger.errors,
            source: transfer
          )
        else
          ia.processor.process
          if ia.processor.errors.present?
            cancel!(msg: 'insufficient funds')
            raise(
              Transfers::ProcessingError,
              "Check Fee #{transfer.id} could not process"
            )
          end
        end
      end
    end
  end
end
