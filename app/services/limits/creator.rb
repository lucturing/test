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
          creator_notes: params.creator_notes,
          limited_object: limited_object,
          limited_object_id: params.limited_object_id,
          limited_object_type: params.limited_object_type,
          limit_type: params.limit_type,
          amount_in_cents: params.amount_in_cents,
          period: params.period,
          activate_on: params.activate_on,
          deactivate_on: params.deactivate_on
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
