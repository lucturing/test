module Accounts
  module ChargeOff
    class Creator
      attr_reader :account, :cx_admin, :errors

      def initialize(account:, cx_admin:)
        @account = account
        @cx_admin = cx_admin
        @errors = []
      end

      def internal_account
        ::InternalAccount.fees_account
      end

      def create_charge_off
        validate
        return nil if @errors.present?

        unless ia.save && ia.persisted?
          @errors << {
            field: 'internal_adjustment',
            error: 'failure to persist internal adjustment'
          }
        end

        account.update(closure_workflow: 'chargeoff') if ia.process
        ia
      end

      def ia_code
        ::InternalAdjustment::LIST[:account_close_charge_off]
      end

      def ia
        @ia ||=
          ::InternalAdjustment.new(
            source: account,
            from: internal_account,
            to: account,
            amount_in_cents: account.last_current_balance,
            creator: Admin.system_account,
            code: ia_code,
            idempotency_key: "#{ia_code}-#{account.class}-#{Date.current}"
          )
      end

      def validate
        if account.last_current_balance == 0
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
