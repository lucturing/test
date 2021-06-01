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
      @limit_restriction ||=
        LimitRestriction.new(
          creator: creator,
          limited_object: limited_object,
          limited_object_type: params.limited_object_type,
          limited_object_id: params.limited_object_id,
          limit_type: params.limit_type,
          amount_in_cents: params.amount_in_cents,
          period: params.period,
          activate_on: params.activate_on,
          deactivate_on: params.deactivate_on
        )
    end

    def create
      Limits::Activator.new(
        params: params,
        limit_restriction: limit_restriction,
        limited_object: limited_object
      ).process
    end

    def limited_object
      params.limited_object_type.constantize.find_by(
        id: params.limited_object_id
      )
    end
  end
end

# {
# limit_type: 'spend',
# limited_object_type: 'Card',
# limited_object_id: 1234,
# period: 'day',
# amount_in_cents: 120000,
# activate_on: '2021-06-01'
# deactivate_on: '2021-08-01'
# }
