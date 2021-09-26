module Limits
  class Creator
    attr_reader :limited_object,
                :notes,
                :limit_type,
                :amount_in_cents,
                :period,
                :creator,
                :activate_on,
                :deactivate_on,
                :errors
    def initialize(
      limited_object:,
      notes:,
      limit_type:,
      amount_in_cents:,
      period:,
      creator:,
      activate_on:,
      deactivate_on:
    )
      @limited_object = limited_object
      @notes = notes
      @limit_type = limit_type
      @amount_in_cents = amount_in_cents
      @period = period
      @creator = creator
      @activate_on = activate_on

      @errors = []
      validate_dates
      validate_limit_type
      validate_period
      validate_amount
      validate_limited_object
    end

    def limit_restriction
      @limit_restriction ||=
        LimitRestriction.new(
          creator: creator,
          creator_notes: notes,
          limited_object: limited_object,
          limit_type: limit_type,
          amount_in_cents: amount_in_cents.abs,
          period: period,
          activate_on: activation_date,
          deactivate_on: deactivation_date
        )
    end

    def create
      Limits::Activator.new(
        params: params,
        limit_restriction: limit_restriction
      ).process
    end

    private

    def activation_date
      @activation_date ||= Date.parse(activate_on)
    end

    def deactivation_date
      @deactivation_date ||= deactivate_on ? Date.parse(deactivate_on) : nil
    end

    def validate_dates
      if deactivation_date && deactivation_date <= activation_date
        @errors << {
          field: 'deactivate_on',
          error: 'Activate_on must be after deactivate_on'
        }
      end
    end

    def validate_limit_type
      limit_types = %w[ach_credit ach_debit card mrdc]

      unless LimitRestriction::ALL_LIMIT_TYPES.include?(limit_type)
        @errors << {
          field: 'limit_type',
          error: "Invalid limit type '#{limit_type}'"
        }
      end
    end

    def validate_period
      unless LimitRestriction::VALID_PERIODS.include?(period)
        @errors << {
          field: 'period',
          error: 'must be day, week, month or year'
        }
      end
    end

    def validate_amount
      if amount_in_cents.to_i < 0
        @errors << {
          field: 'amount_in_cents',
          error: 'Amount must be greater than 0'
        }
      end
    end

    def validate_limited_object
      unless limited_object.is_a?(Card) || limited_object.is_a?(Account)
        @errors << {
          field: 'limited_object',
          error:
            'Limited Object is not an acceptable type, must be a Card or an Account'
        }
      end
    end
  end
end
