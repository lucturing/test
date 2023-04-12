module PersonApplications
  module Kyc
    module ZetaAlloy
      module Responders
        class Base
          attr_reader :person_application, :response

          delegate :data, to: :response

          def initialize(person_application:, response:)
            @person_application = person_application
            @response = response
          end
        end
      end
    end
  end
end
