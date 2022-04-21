module Limits
  class UpdaterJob < ActiveJob::Base
    SUPPORTED_CLASSES = [Account.name, Card.name].freeze

    queue_as :low

    def perform(obj_id:, obj_class:)
      return unless obj_class.in?(SUPPORTED_CLASSES)

      obj = obj_class.constantize.find_by(id: obj_id)
      unless obj.present?
        raise SafeJobRetryError,
              "Could not find a #{obj_class} with ID #{obj_id}"
      end

      Limits::Upserter.new(
        limited_object: obj,
        context: LimitRestriction::RISK_UPDATED_CONTEXT
      ).process
    end
  end
end
