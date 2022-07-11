module InternalAdjustments
  class ChargeCreator
    attr_reader :source, :creator, :ia, :errors

    def initialize(source:, creator: nil)
      @source = source
      @creator = creator || Admin.system_account
      @errors = []
    end

    def process
      unless ia.to.present?
        @errors << {
          field: 'to',
          error: 'Zeta operational account is not configured'
        }
      end
      unless ia.amount_in_cents > 0
        @errors << { field: 'amount_in_cents', error: 'Amount is invalid' }
      end

      return nil unless errors.empty?

      if ia.save
        return ia
      else
        ia
          .errors
          .messages
          .map do |attr, value|
            @errors << { field: attr.to_s, error: value.join(', ') }
          end
        nil
      end
    end

    def chargable_amount
      Fee::FEES[type_code] || 0
    end

    def type_code
      @type_code ||=
        if source.is_a?(Transfer) && source.wire?
          Fee::WIRE_KEY
        elsif source.is_a?(CardEvent) && source.is_out_of_network_atm?
          Fee::OUT_OF_NETWORK_ATM_KEY
        else
          nil
        end
    end

    def ia
      @ia ||=
        InternalAdjustment.new(
          source: source,
          from: source.account,
          to: InternalAccount.fees_account,
          amount_in_cents: chargable_amount,
          creator: creator,
          code: type_code,
          idempotency_key: ikey
        )
    end

    def ikey
      @ikey ||= "#{type_code}-#{source.class}-#{source.id}"
    end
  end
end
