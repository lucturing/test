module Canary
  module Escalations
    class Email
      class << self
        def notify(issue_type:, message:, severity: :low)
          msg = message + '<br /><br />Stay frosty,<br />Canary'
          if severity == :high
            CanaryMailer.escalate(
              subject:
                "[#{severity.to_s.upcase}] A #{
                  issue_type
                } issue needs attention immediately",
              message: msg
            )
          else
            CanaryMailer.notify(
              subject:
                "[#{severity.to_s.upcase}] A #{
                  issue_type
                } issue needs attention",
              message: msg
            )
          end
        end
      end
    end
  end
end
