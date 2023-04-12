module PersonApplications
  module Tp
    module Responders
      class Success
        attr_reader :person_application, :response

        def initialize(person_application:, response:)
          @person_application = person_application
          @response = response
        end

        def process
          true
        end
      end
    end
  end
end
