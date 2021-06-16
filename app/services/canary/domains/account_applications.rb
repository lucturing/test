module Canary
  module Domains
    class AccountApplications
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
          location: 'Canary::Monitors::Domains::AccountApplications',
          message: "Undefined domain method ##{action}"
        )
      end

      def submission_checker
        obj = AccountApplication.find_by(id: @args.id)
        Monitors::AccountApplications::SubmissionChecker.new(
          account_application: obj
        ).process
      end
    end
  end
end
