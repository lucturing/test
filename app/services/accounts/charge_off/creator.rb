module Accounts
  module ChargeOff
    class Creator
      attr_reader :account, :errors

      def initialize(account:)
        @account = account
        @errors = []
      end

      def internal_account
        ::InternalAccount.fees_account
      end

      def code
        ::InternalAdjustment::CHARGE_OFF_CODE
      end

      def create_charge_off
        account.raw_balance_data(force_refresh: true)
        account.reload
        validate
        return @errors if @errors.present?

        ia =
          ::InternalAdjustment.create(
            source: account,
            from: internal_account,
            to: account,
            amount_in_cents: account.last_current_balance,
            creator: Admin.system_account,
            code: code,
            idempotency_key: "#{code}-#{account.class}-#{Date.current}"
          )

        if ia.present?
          result = ia.process

          if !result
            @errors << {
              field: 'internal_adjustment',
              error: 'could not be processed'
            }
            return false
          elsif result.errors.present?
            return result.errors
          else
            account.update(closure_workflow: 'chargeoff')
          end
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
