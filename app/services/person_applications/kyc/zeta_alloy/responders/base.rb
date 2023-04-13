module PersonApplications
  module Kyc
    module ZetaAlloy
      module Responders
        class Base
          attr_reader :person_application, :response

          def initialize(person_application:, response:)
            @person_application = person_application
            @response = response
          end

          def data
            @data ||= response&.data || OpenStruct.new
          end
        end
      end
    end
  end
end
