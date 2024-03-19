module Transfers
  module Handlers
    class CounterpartyBase < Base
      def counterparty
        @counterparty ||=
          if transfer.from.is_a?(Counterparty)
            transfer.from
          elsif transfer.to.is_a?(Counterparty)
            transfer.to
          end
      end

      def counterparty_token
        counterparty.external_key_for(client: account.bank_client)&.token
      end

      def eligible_from_types
        if transfer.to_type == 'Counterparty'
          %w[Account Subaccount Goal BillReserve]
        elsif transfer.to_type == 'Account'
          %w[Counterparty]
        elsif transfer.to.is_a?(Subaccount)
          %w[Counterparty]
        end
      end

      def eligible_to_types
        if transfer.from_type == 'Counterparty'
          %w[Account Subaccount Goal BillReserve]
        elsif transfer.from_type == 'Account'
          %w[Counterparty]
        elsif transfer.from.is_a?(Subaccount)
          %w[Counterparty]
        end
      end

      def validate_transfer
        if transfer.internal_book?
          cancel!(msg: 'Cant use ACH processing on an internal book transfer')
          raise Transfers::ProcessingError.new(
                  "Field 'from' and 'to' require internal book processing"
                )
        end
        if transfer.processed_at.present?
          raise Transfers::ProcessingError.new(
                  'Transfer has already been processed'
                )
        end
        if transfer.amount_in_cents == 0
          raise Transfers::ProcessingError.new(
                  '$0 transfers cannot be processed'
                )
        end

        unless transfer.from.present?
          cancel!(msg: 'invalid from_type')
          raise Transfers::ProcessingError.new("Field 'from' cannot be nil")
        end

        unless transfer.to.present?
          cancel!(msg: 'invalid to_type')
          raise Transfers::ProcessingError.new("Field 'to' cannot be nil")
        end

        unless eligible_from_types &&
                 transfer.from&.class.to_s.in?(eligible_from_types)
          cancel!(msg: 'invalid from_type')
          raise Transfers::ProcessingError.new("Invalid 'from' type")
        end

        unless eligible_to_types &&
                 transfer.to&.class.to_s.in?(eligible_to_types)
          cancel!(msg: 'invalid to_type')
          raise Transfers::ProcessingError.new("Invalid 'to' type")
        end

        unless account
          cancel!(msg: 'could not locate account')
          raise Transfers::ProcessingError.new(
                  "Transfer #{transfer.id} could not locate the account to use"
                )
        end

        if transfer.from.is_a?(Account) &&
             account.available_balance < amount_in_cents
          cancel!(msg: 'insufficient funds', nsf: true)
          raise(
            Transfers::ProcessingError,
            "Cannot send ACH Transfer #{transfer.id}; account does not have sufficient funds"
          )
        end

        if account.demo?
          cancel!(msg: 'demo accounts cannot transfer funds')
          raise Transfers::ProcessingError.new(
                  'Demo accounts cannot transfer funds'
                )
        end
      end
    end
  end
end
