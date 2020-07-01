module Transfers
  module Handlers
    class AccountAndCounterparty < Base
      def validate_transfer
        if transfer.processed_at.present?
          raise Transfers::ProcessingError.new(
                  "#{transfer.id} has already been processed"
                )
        end
        unless from.class.to_s.in?(%w[Counterparty Account])
          raise Transfers::ProcessingError.new(
                  "'from' must be an Account or a Counterparty"
                )
        end

        unless to.class.to_s.in?(%w[Counterparty Account])
          raise Transfers::ProcessingError.new(
                  "'to' must be an Account or a Counterparty"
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
        if from.is_a?(Account)
          {
            account_id: from.tp_id,
            amount: amount_in_dollars,
            counterparty_id: to.tp_id,
            direction: 'debit',
            sec_code: 'ppd',
            service: service
          }
        elsif to.is_a?(Account)
          {
            account_id: to.tp_id,
            amount: amount_in_dollars,
            counterparty_id: from.tp_id,
            direction: 'credit',
            sec_code: 'ppd',
            service: service
          }
        else
          raise Transfers::ProcessingError.new(
                  "Unable to process Transfer #{transfer.id}"
                )
        end
      end
    end
  end
end
