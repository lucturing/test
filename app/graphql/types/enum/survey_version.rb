module Types
  module Enum
    class SurveyVersion < Base
      graphql_name 'SurveyVersion'
      description "The version identifier of a survey a user can respond to. One of #{
                    SurveyResponse.survey_versions.values.map { |v|
                      "\"#{v}\""
                    }.join(', ')
                  }"

      SurveyResponse.survey_versions.values.each { |val| value val }
    end
  end
end
