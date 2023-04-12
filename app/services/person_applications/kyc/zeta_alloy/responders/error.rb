module PersonApplications
  module Kyc
    module ZetaAlloy
      module Responders
        class Error < Base
          def process
            ErrorLog.create(
              location: "#{self.class}#process",
              source: person_application,
              message: 'Zeta Alloy Error',
              data: {
                status: response.status,
                data: response.data
              }
            )
          end
        end
      end
    end
  end
end
