module Activity
  class Base
    attr_reader :activity_event

    delegate :event, :id, :meta, :user, to: :activity_event

    def initialize(activity_event:)
      @activity_event = activity_event
    end

    def process
      raise NotImplementedError.new(
              "#process is not implemented for #{self.class}"
            )
    end

    def process_async
      raise NotImplementedError.new(
              "#process_async is not implemented for #{self.class}"
            )
    end

    def send_push_to?
      raise NotImplementedError.new(
              "#send_push_to? is not implemented for #{self.class}"
            )
    end
  end
end
