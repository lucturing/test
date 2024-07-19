module Sockets
  class DeliveryJob < ActiveJob::Base
    queue_as :urgent

    def perform(obj_id:, obj_type:, event:, data: nil)
      obj = obj_type.constantize.find_by(id: obj_id)
      return unless obj
      extra_data = data ? JSON.parse(data) : {}

      deliverer =
        Sockets::Deliverer.new(obj: obj, event: event, data: extra_data)
      deliverer.process
    end
  end
end
