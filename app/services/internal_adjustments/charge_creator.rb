module InternalAdjustments
  class ChargeCreator
    FEES = { wire_fee: 3000 }

    attr_reader :source, :creator, :ia, :errors

    def initialize(source:, creator: nil)
      @source = source
      @creator = creator || Admin.system_account
      @errors = []
      build
    end

    def process
      unless ia.from.present?
        @errors << {
          field: 'from',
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
      FEES[type_code] || 0
    end

    def type_code
      @type_code ||= source.is_a?(Transfer) && source.wire? ? :wire_fee : nil
    end

    private

    def build
      @ia =
        InternalAdjustment.new(
          source: source,
          from: InternalAccount.fees_account,
          to: source.account,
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
