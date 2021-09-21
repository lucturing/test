module Limits
  class Creator
    attr_reader :params,
                :creator,
                :limit_restriction,
                :errors,
                :activation_date,
                :deactivation_date

    def initialize(params:, creator:)
      @params = OpenStruct.new(params)
      @creator = creator
      @errors = []
      build
    end

    def build
      validate_params

      @limit_restriction ||=
        LimitRestriction.new(
          creator: creator,
          creator_notes: params.creator_notes,
          limited_object: limited_object,
          limited_object_id: params.limited_object_id,
          limited_object_type: params.limited_object_type,
          limit_type: params.limit_type,
          amount_in_cents: params.amount_in_cents.to_i.abs,
          period: params.period,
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

    def limited_object
      params.limited_object_type.constantize.find_by(
        id: params.limited_object_id
      )
    rescue NameError
      nil
    end

    def validate_params
      @activation_date =
        if params.activate_on.is_a?(String)
          Date.parse(params.activate_on)
        else
          params.activate_on
        end

      @deactivation_date =
        if params.deactivate_on.present?
          if params.deactivate_on.is_a?(String)
            Date.parse(params.deactivate_on)
          else
            params.deactivate_on
          end
        else
          nil
        end

      if deactivation_date && deactivation_date <= activation_date
        @errors << {
          field: 'deactivate_on',
          error: 'must occur after deactivate_on'
        }
      end

      limit_types = %w[ach_credit ach_debit card mrdc]

      unless limit_types.include? params.limit_type
        @errors << { field: 'limit_type', error: 'Invalid limit type' }
      end

      if params.amount_in_cents.to_i.abs < 0
        @errors << {
          field: 'amount_in_cents',
          error: ' must be greater than 0'
        }
      end

      unless params.limited_object.is_a?(::Card) ||
               params.limited_object.is_a?(::Account)
        @errors << {
          field: 'limited_object',
          error:
            'Limited Object is not an acceptable type, must be card or account'
        }
      end

      unless LimitRestriction::VALID_PERIODS.include? params.period
        @errors << {
          field: 'period',
          error: 'must be day, week, month or year'
        }
      end
    end
  end
end
