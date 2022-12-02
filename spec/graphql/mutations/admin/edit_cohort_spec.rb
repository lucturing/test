require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::Admin::EditCohort do
  let!(:admin) { create(:admin) }
  let(:cohort) { create(:cohort, active: true, features: [], name: 'beta') }
  let!(:user) { create(:user, cohort_id: cohort.id) }
  let(:ctx) { { current_admin: admin } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

  let(:args) { { id: cohort.id, features: %w[overview_charts] } }

  context 'admin is not signed in' do
    let(:ctx) { { current_admin: nil } }

    it 'returns an empty response' do
      expect(subject.resolve(**args)).to eq OpenStruct.new(
           cohort: nil,
           errors: [
             { path: %w[attributes admin], message: 'must be signed in' }
           ]
         )
    end
  end

  context 'with valid arguments' do
    it 'returns an error response if the cohort cant be found' do
      expect(
        subject.resolve(id: '1234', features: %w[overview_charts])
      ).to eq OpenStruct.new(
           cohort: nil,
           errors: [{ path: %w[attributes id], message: 'does not exist' }]
         )
    end

    it 'returns the expected response when successful' do
      expect(
        subject.resolve(id: cohort.id, features: %w[overview_charts])
      ).to eq OpenStruct.new(cohort: cohort, errors: [])
    end

    it 'updates cohort features' do
      expect(cohort.features).to eq []
      subject.resolve(id: cohort.id, features: %w[overview_charts])
      expect(cohort.reload.features).to eq %w[overview_charts]
    end

    it 'updates users in the cohort' do
      expect(user.cohort_features).to eq []
      subject.resolve(id: cohort.id, features: %w[overview_charts])
      expect(user.reload.cohort_features).to eq %w[overview_charts]
    end

    it 'deactivates a cohort' do
      expect(cohort.active).to eq true
      subject.resolve(id: cohort.id, active: false)
      expect(cohort.reload.active).to eq false
    end

    it 'activates a cohort' do
      cohort.update(active: false)
      subject.resolve(id: cohort.id, active: true)
      expect(cohort.reload.active).to eq true
    end

    it 'does nothing if cohort is nil' do
      subject.resolve(id: cohort.id)
      expect(cohort.reload.active).to eq true
    end
  end

  describe 'integration' do
    let(:query_string) { <<-GRAPHQL }
        mutation adminEditCohort($input: EditCohortInput!) {
          adminEditCohort(input: $input) {
            cohort {
              id
              name
              features
            }
            errors {
              path
              message
            }
          }
        }
      GRAPHQL

    context 'cohort type' do
      let(:response) do
        mutation(
          query_string,
          variables: {
            input: {
              id: cohort.id,
              features: %w[overview_charts]
            }
          },
          context: {
            current_admin: admin
          }
        )
      end

      it 'should return the expected response' do
        expect(response.data['adminEditCohort']['errors']).to eq []
        expect(response.data['adminEditCohort']['cohort']['id']).to eq cohort.id
             .to_s
        expect(response.data['adminEditCohort']['cohort']['name']).to eq cohort
             .name
        expect(response.data['adminEditCohort']['cohort']['features']).to eq %w[
             overview_charts
           ]
      end
    end
  end
end
