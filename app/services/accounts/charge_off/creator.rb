module Accounts
  module ChargeOff
    class Creator
      attr_reader :account, :errors
      CODE = 'account_close_charge_off'

      def initialize(account:)
        @account = account
        @errors = []
      end

      def internal_account
        ::InternalAccount.fees_account
      end

      def create_charge_off
        return nil unless account.present?
        validate
        return @errors if @errors.present?

        ia =
          ::InternalAdjustment.new(
            source: account,
            from: internal_account,
            to: account,
            amount_in_cents: account.last_current_balance,
            creator: Admin.system_account,
            code: CODE,
            idempotency_key: "#{CODE}-#{account.class}-#{Date.current}"
          )

        if ia.present?
          ia.process
          account.update(closure_workflow: 'chargeoff')
        end
        ia
      end

      def validate
        unless account.last_current_balance > 0
          @errors << {
            field: 'balance',
            error: 'must be above 0 to charge off'
          }
        end

        unless internal_account.present?
          @errors << { field: 'internal_account', error: 'could not be found' }
        end

        unless internal_account.bank_client == account.bank_client
          @errors << {
            field: 'internal_account',
            error: 'does not match account bank client'
          }
        end
      end
    end
  end
end
