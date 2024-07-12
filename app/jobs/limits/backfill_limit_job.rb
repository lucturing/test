module Limits
  class BackfillLimitJob < ActiveJob::Base
    SUPPORTED_CLASSES = [Account.name, Card.name].freeze

    queue_as :low

    def perform(obj_id:, obj_class:, limit_type:)
      obj = obj_class.constantize.find_by(id: obj_id)

      if obj.is_a?(Account)
        Limits::Upserters::Account
          .new(obj: obj, context: 'backfill')
          .process(limit_types: [limit_type])
      elsif obj.is_a?(Card)
        Limits::Upserters::Card
          .new(obj: obj, context: 'backfill')
          .process(limit_types: [limit_type])
      end
    end
  end
end
