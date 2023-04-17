module PersonApplications
  module Kyc
    module ZetaAlloy
      module Responders
        class Error < Base
          def process
            ErrorLog.create(
              location: "#{self.class}#process",
              source: person_application,
              message: 'Alloy Error',
              data: {
                status: response.status,
                data: response.data
              },
              escalation: ErrorLog::SRE_ESCALATION
            )
          end
        end
      end
    end
  end
end
