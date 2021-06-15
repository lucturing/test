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

          Escalations::Sre.new.send(
            "Account Application ##{aa.id} failed to submit.",
            { id: aa.id }
          )
        end
      end
    end
  end
end
