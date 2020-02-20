module Activity
  class Manager < Base
    PROCESSORS = {
      user_created: Activity::UserCreated
    }

    def handle_async?
      meta.with_indifferent_access['async'].to_s == 'true'
    end

    def process
      raise NotImplementedError.new("Handler not implemented for #{event}") unless PROCESSORS[event.to_sym].present?

      PROCESSORS[event.to_sym].new(
        activity_event: activity_event
      ).send(handle_async? ? :process_async : :process)
    end
  end
end