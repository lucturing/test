module Canary
  module Domains
    class Base
      attr_reader :evt, :args, :action, :obj

      def initialize(evt, args = {})
        @evt = evt
        split = evt.split('.')
        @action = split[1..split.length - 1].join('_')
        @args = OpenStruct.new(args)
        @obj = find_object if respond_to?(:find_object)
      end

      def async_job_class
        UrgentAsyncJob
      end

      def process
        if args.async
          if args.wait_until
            async_job_class.set(wait_until: args.wait_until)
          else
            async_job_class
          end.perform_later(evt: evt, args: args.to_h.except(:async))
        else
          send(action.to_sym)
        end
      rescue NoMethodError => e
        ErrorLog.create(
          data: { evt: evt, args: args },
          location: "Canary::Monitors::Domains::#{self.class.to_s}",
          message: "Undefined domain method ##{action}"
        )
      end
    end
  end
end
