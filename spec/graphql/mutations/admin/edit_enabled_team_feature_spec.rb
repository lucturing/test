require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::Admin::EditEnabledTeamFeature do
  let(:admin) { create(:admin) }
  let(:team) { create :team }

  let(:ctx) { { current_admin: admin } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }
  let(:feature) { 'smart_bills' }
  let!(:team_feature) { create :team_feature, name: feature }
  let(:resolve) do
    subject.resolve(team_id: team.id, feature: feature, enabled: true)
  end

  describe '#resolve' do
    context 'without an authenticated admin' do
      let(:ctx) { { current_admin: nil } }

      it 'returns an error response' do
        ctx.update(current_admin: nil)
        expect(resolve).to eq OpenStruct.new(
             team: nil,
             errors: [path: %w[attributes admin], message: 'must be signed in']
           )
      end
    end

    context 'with an authenticated admin' do
      it 'enables the team feature' do
        expect(team.enabled_features).to be_empty

        resolve

        expect(team.reload.enabled_features).to contain_exactly team_feature
      end
    end
  end

  describe 'integration' do
    let(:query_string) { <<-GRAPHQL }
        mutation adminEditEnabledTeamFeature($input: EditEnabledTeamFeatureInput!) {
          adminEditEnabledTeamFeature(input: $input) {
            team { 
              features
            }
            errors {
              path
              message
            }
          }
        }
      GRAPHQL

    let(:response) do
      mutation(
        query_string,
        variables: {
          input: {
            team_id: team.id,
            feature: feature,
            enabled: true
          }
        },
        context: {
          current_admin: admin
        }
      )
    end

    it 'should return the expected response' do
      r = response.data['adminEditEnabledTeamFeature']
      expect(r['team']['features']).to eq [feature]
      expect(r['errors']).to eq []
    end
  end
end
