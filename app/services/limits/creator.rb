module Limits
  class Creator
    attr_reader :params, :creator, :limit_restriction, :errors

    def initialize(params:, creator:)
      @params = OpenStruct.new(params)
      @creator = creator
      @errors = []
      build
    end

    def build
      activation_date =
        if params.activate_on.is_a?(String)
          Date.parse(params.activate_on)
        else
          activate_on
        end

      deactivation_date =
        if params.deactivate_on.is_a?(String)
          Date.parse(params.deactivate_on)
        else
          deactivate_on
        end

      if deactivation_date <= activation_date
        @errors << 'Deactivation date must occur after activation date'
      end

      limit_types = %w[ach_credit ach_debit card mrdc]

      unless limit_types.includes? params.limit_type
        @errors << 'Invalid limit type'
      end

      @errors << 'Limit amount must be greater than 0' if amount_in_cents <= 0

      unless params.limited_object.is_a?(::Card) ||
               params.limited_object.is_a?(::Account)
        @errors <<
          "Limited Object is not an acceptable type, must be card or account and not #{
            params.limited_object
          }"
      end

      unless LimitRestriction::VALID_PERIODS.includes? params.period
        @errors <<
          "Period must be day, week, month or year and not #{params.period}"
      end

      @limit_restriction ||=
        LimitRestriction.new(
          creator: creator,
          creator_notes: params.creator_notes,
          limited_object: limited_object,
          limited_object_id: params.limited_object_id,
          limited_object_type: params.limited_object_type,
          limit_type: params.limit_type,
          amount_in_cents: params.amount_in_cents,
          period: params.period,
          activate_on: activation_date,
          deactivate_on: deactivation_date
        )
    end

    def create
      Limits::Activator.new(
        params: params, limit_restriction: limit_restriction
      ).process
    end

    def limited_object
      params.limited_object_type.constantize.find_by(
        id: params.limited_object_id
      )
    rescue NameError
      nil
    end
  end
end
