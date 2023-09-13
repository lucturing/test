module PersonApplications
  module Kyc
    module Evaluations
      module Responders
        class Error
          attr_reader :person_application, :response

          def initialize(person_application:, response:)
            @person_application = person_application
            @response = response
          end

          def process
            ErrorLog.create(
              location: "#{self.class}#process",
              source: person_application,
              message: 'Alloy Error',
              data: {
                status: response.status,
                data: response&.data
              },
              escalation: ErrorLog::SRE_ESCALATION
            )
          end
        end
      end
    end
  end
end
