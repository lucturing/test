module Canary
  module Domains
    class Counterparties
      attr_reader :evt, :args, :action

      def initialize(evt, args = {})
        @evt = evt
        split = evt.split('.')
        @action = split[1..split.length - 1].join('_')
        @args = OpenStruct.new(args)
      end

      def process
        if args.async
          if args.wait_until
            LowAsyncJob.set(wait_until: args.wait_until)
          else
            LowAsyncJob
          end.perform_later(evt: evt, args: args.to_h.except(:async))
        else
          send(action.to_sym)
        end
      rescue NoMethodError => e
        ErrorLog.create(
          data: { evt: evt, args: args },
          location: 'Canary::Monitors::Domains::Counterparties',
          message: "Undefined domain method ##{action}"
        )
      end

      def auto_verification_checker
        Monitors::Counterparties::AutoVerificationChecker.new.process
      end
    end
  end
end
