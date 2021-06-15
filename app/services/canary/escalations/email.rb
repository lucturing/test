module Canary
  module Escalations
    class Email
      def send(issue_type:, message:, severity: :low)
        if severity == :high
          CanaryMailer.escalate(
            subject:
              "[#{severity.to_s.upcase}] A #{
                issue_type
              } issue needs attention immediately",
            message: message
          )
        else
          CanaryMailer.notify(
            subject:
              "[#{severity.to_s.upcase}] A #{issue_type} issue needs attention",
            message: message
          )
        end
      end
    end
  end
end
