module InternalAdjustments
  class CreditCreator
    attr_reader :source, :reason, :amount_in_cents, :creator, :errors,
                :to_account, :ikey

    def initialize(
      source: nil,
      amount_in_cents: nil,
      reason: nil,
      creator: nil,
      to_account: nil,
      ikey: nil
    )
      @source = source
      @amount_in_cents = amount_in_cents
      @reason = reason
      @to_account = to_account || source&.try(:account)
      @creator = creator || Admin.system_account
      @ikey = ikey || default_ikey
      @errors = []
    end

    def process
      unless ia.from.present?
        @errors << {
          field: 'from',
          error: 'Zeta operational account is not configured'
        }
      end

      unless ia.amount_in_cents&.positive?
        @errors << { field: 'amount_in_cents',
                     error: 'Amount is invalid' }
      end

      return nil unless errors.empty?

      if ia.save
        ia
      else
        ia
          .errors
          .messages
          .map do |attr, value|
            @errors << { field: attr.to_s, error: value.join(', ') }
          end
        nil
      end
    rescue ActiveRecord::RecordNotUnique, ActiveRecord::RecordInvalid
      @errors << {
        field: 'idempotency_key',
        error: 'Has already been used before'
      }
      false
    end

    def type_code
      @type_code ||=
        if source.is_a?(Trace) && source.should_refund_atm_fee?
          Fee::ATM_FEE_CREDIT_KEY
        else
          'other'
        end
    end

    def credit_amount
      if type_code == Fee::ATM_FEE_CREDIT_KEY
        amount_in_cents || source.try(:atm_network_fee_in_cents)
      else
        amount_in_cents
      end
    end

    def ia
      @ia ||=
        InternalAdjustment.new(
          source:,
          from: InternalAccount.fees_account,
          to: to_account,
          amount_in_cents: credit_amount,
          realized_amount_in_cents: credit_amount,
          creator:,
          code: type_code,
          reason:,
          idempotency_key: ikey
        )
    end

    def default_ikey
      @default_ikey ||= "#{type_code}-#{to_account.id}-credit-#{Time.current.beginning_of_minute.iso8601}"
    end
  end
end
