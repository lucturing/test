module Mutations
  class CreateSurveyResponse < BaseMutation
    description 'Create a survey response record'

    argument :survey_version, Types::Enum::SurveyVersion, required: true
    argument :dismissed, Boolean, required: false
    argument :results, GraphQL::Types::JSON, required: false

    field :ok, Boolean, null: false
    field :errors, [Types::ErrorType], null: true

    def resolve(survey_version:, dismissed: false, results: {})
      if current_user.blank?
        return(
          OpenStruct.new(
            ok: false,
            errors: [error_response('user', 'must be signed in')]
          )
        )
      end

      survey_response =
        SurveyResponse.new(
          user: current_user,
          survey_version: survey_version,
          dismissed: dismissed,
          results: results
        )

      # If user has already taken the survey, do not prompt them again
      unless dismissed
        Alert
          .where(user: current_user, event: 'pmf_survey_triggered')
          .each(&:dismiss!)
      else
        Alert
          .where(user: current_user, event: 'pmf_survey_triggered')
          .each(&:action!)
      end

      if survey_response.save
        unless dismissed
          SlackNotifier.send(
            '',
            blocks:
              Slack::Formatters::SurveyResponse.new(survey_response)
                .to_slack_blocks_format,
            user_activity: true,
            channel: :survey
          )
        end

        OpenStruct.new(ok: true, errors: [])
      else
        OpenStruct.new(ok: false, errors: model_errors(survey_response))
      end
    end
  end
end
