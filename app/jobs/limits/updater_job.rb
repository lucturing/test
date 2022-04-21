module Limits
  class UpdaterJob < ActiveJob::Base
    queue_as :low

    def perform(obj_id:, obj_class:)
      obj = obj_class.constantize.find_by(id: obj_id)
      unless obj.present?
        raise SafeJobRetryError,
              "Could not find a #{obj_class} with ID #{obj_id}"
      end
    end
  end
end
