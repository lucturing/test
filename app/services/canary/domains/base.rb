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
          end.perform_later(evt: evt, args: args.to_h.except(:async).to_json)
        else
          if (methods - Object.methods).include?(action.to_sym)
            send(action.to_sym)
          else
            ErrorLog.create(
              data: {
                evt: evt,
                args: args.to_h
              },
              location: self.class.name,
              message: "Undefined domain method ##{action}"
            )
          end
        end
      end
    end
  end
end
