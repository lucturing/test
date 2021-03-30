require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::CreateSurveyResponse do
  let(:user) { create :user }
  let(:ctx) { { current_user: user } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }
  let(:survey_version) { SurveyResponse.survey_versions[:pmf_1] }

  describe '#resolve' do
    context 'without an authenticated user' do
      let(:ctx) { {} }

      it 'returns an error response' do
        expect(
          subject.resolve(survey_version: survey_version)
        ).to have_attributes(
          ok: false,
          errors: [{ path: %w[attributes user], message: 'must be signed in' }]
        )
      end
    end

    context 'dismissing survey prompt' do
      it 'creates a new response record' do
        expect { subject.resolve(survey_version: survey_version) }.to change(
          SurveyResponse,
          :count
        ).by(1)
      end

      it 'responds ok' do
        expect(
          subject.resolve(survey_version: survey_version)
        ).to have_attributes(ok: true, errors: [])
      end
    end

    context 'answering survey prompt' do
      let(:results) do
        [
          { 'order' => 1, 'prompt' => 'how sad are you now', 'answer' => 3 },
          {
            'order' => 2,
            'prompt' => 'how sad would you be without us',
            'answer' => 5
          }
        ]
      end
      it 'creates a new response record' do
        expect {
          subject.resolve(survey_version: survey_version, results: results)
        }.to change(SurveyResponse, :count).by(1)
      end

      it 'saves the JSON content appropriately' do
        subject.resolve(survey_version: survey_version, results: results)
        expect(SurveyResponse.last.results).to eq results
      end
    end
  end

  context 'integration' do
    let(:query_string) do
      <<~GRAPHQL
      mutation createSurveyResponse($input: CreateSurveyResponseInput!){
        createSurveyResponse(input: $input){
          errors {
            message
          }
          ok
        }
      }      
      GRAPHQL
    end

    let(:variables) do
      {
        input: {
          surveyVersion: 'pmf_1',
          dismissed: true,
          results: [{ prompt: 'Would you be sad?', answer: 'yes' }]
        }
      }
    end

    let(:response) do
      mutation(
        query_string,
        variables: variables, context: { current_user: user }
      )
    end

    it 'should return the expected response' do
      data = response.data['createSurveyResponse']
      expect(data['ok']).to eq true
      expect(data['errors']).to eq []
    end
  end
end
