module InternalAdjustments
  class InterestPaymentCreator
    TYPE_CODE = 'interest_disbursement'

    attr_reader :account, :creator, :amount_in_cents, :errors

    def initialize(account:, amount_in_cents:)
      @account = account
      @creator = Admin.system_account
      @amount_in_cents = amount_in_cents
      @errors = []
    end

    def payable_account
      InternalAccount.fees_account
    end

    def process
      unless payable_account
        @errors << {
          field: 'from',
          error: 'Zeta operational account is not configured'
        }
      end
      unless amount_in_cents > 0
        @errors << { field: 'amount_in_cents', error: 'Amount is invalid' }
      end

      return nil unless errors.empty?
      ia.save

      unless ia.persisted?
        ia
          .errors
          .messages
          .map do |attr, value|
            @errors << { field: attr.to_s, error: value.join(', ') }
          end
      end
      ia
    end

    def ia
      @ia ||=
        InternalAdjustment.new(
          source: account,
          from: payable_account,
          to: account,
          amount_in_cents: amount_in_cents,
          creator: creator,
          code: TYPE_CODE,
          idempotency_key:
            "#{TYPE_CODE}-#{account.class}-#{account.id}-#{Date.today.iso8601}"
        )
    end
  end
end
