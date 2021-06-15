module Canary
  module Domains
    class CheckDeposits
      attr_reader :evt, :args, :action, :obj

      def initialize(evt, args = {})
        @evt = evt
        split = evt.split('.')
        @action = split[1..split.length - 1].join('_')
        @args = OpenStruct.new(args)
        @obj = CheckDeposit.find_by(id: @args.id) if @args.id
      end

      def process
        send(action.to_sym)
      rescue NoMethodError => e
        # log this
        true
      end

      def stalled_checker
        if args.async
          UrgentAsyncJob.perform_later(evt: 'check_deposits.stalled_checker')
        else
          Monitors::CheckDeposits::StalledChecker.new.process
        end
      end

      def failed_submit_checker
        if args.async
          UrgentAsyncJob.perform_later(
            evt: 'check_deposits.failed_submit_checker'
          )
        else
          Monitors::CheckDeposits::FailedSubmitChecker.new.process
        end
      end
    end
  end
end
