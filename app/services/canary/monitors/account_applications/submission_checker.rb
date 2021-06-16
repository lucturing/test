module Canary
  module Monitors
    module AccountApplications
      class SubmissionChecker
        attr_reader :aa

        def initialize(account_application:)
          @aa = account_application
        end

        def process
          return true if account_application.tp_id

          Escalations::Sre.notify(
            "Account Application ##{aa.id} failed to submit.",
            { id: aa.id }
          )
          ErrorLog.create(
            data: { id: aa.id },
            location:
              'Canary::Monitors::AccountApplications::SubmissionChecker',
            message: 'Account Application failed to submit',
            no_notify: true,
            source: aa
          )
        end
      end
    end
  end
end
