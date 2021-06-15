module Canary
  module Domains
    class AccountApplications
      attr_reader :evt, :args, :action, :obj

      def initialize(evt, args = {})
        @evt = evt
        split = evt.split('.')
        @action = split[1..split.length - 1].join('_')
        @args = OpenStruct.new(args)
        @obj = AccountApplication.find_by(id: @args.id) if @args.id
      end

      def process
        send(action.to_sym)
      rescue NoMethodError => e
        # log this
        true
      end

      def submission_checker
        if args.async
          if args.wait_until
            UrgentAsyncJob.set(wait_until: args.wait_until)
          else
            UrgentAsyncJob
          end.perform_later(
            evt: 'account_applications.submission_checker', args: { id: obj.id }
          )
        else
          Monitors::AccountApplications::SubmissionChecker.new(
            account_application: obj
          ).process
        end
      end
    end
  end
end
