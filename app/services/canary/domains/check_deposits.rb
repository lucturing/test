module Canary
  module Domains
    class CheckDeposits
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
            UrgentAsyncJob.set(wait_until: args.wait_until)
          else
            UrgentAsyncJob
          end.perform_later(evt: evt, args: args.to_h.except(:async))
        else
          send(action.to_sym)
        end
      rescue NoMethodError => e
        ErrorLog.create(
          data: { evt: evt, args: args },
          location: 'Canary::Monitors::Domains::CheckDeposits',
          message: "Undefined domain method ##{action}"
        )
      end

      def stalled_checker
        Monitors::CheckDeposits::StalledChecker.new.process
      end

      def failed_submit_checker
        Monitors::CheckDeposits::FailedSubmitChecker.new.process
      end

      def upstream_parity_checker
        Monitors::CheckDeposits::UpstreamParityChecker.new.process
      end
    end
  end
end
