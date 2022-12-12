require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::PushSettings do
  let(:user) { create :user, :with_account }
  let!(:team) { user.accounts.first.team }
  let(:ctx) { { current_user: user } }

  subject { described_class.new(object: nil, context: ctx, field: nil) }

  describe '#resolve' do
    it 'returns expected result' do
      expect(subject.resolve).to eq(
        user.team_memberships.find_by(team_id: team.id)
      )
    end

    context 'user not logged in' do
      let(:ctx) { {} }

      it 'returns nil' do
        expect(subject.resolve).to be nil
      end
    end
  end

  describe 'integration' do
    let(:query_string) { <<-GRAPHQL }
      query pushSettings($teamId: ID) {
        pushSettings(teamId: $teamId) {
          pushBalanceUpdates
          pushNewCharges
          pushPartnerAlerts
        }
      }
    GRAPHQL

    let(:response) do
      query(query_string, variables: { team_id: team.id }, context: ctx)
    end

    it 'should return the expected response' do
      expect(response.data['pushSettings']).to match(
        'pushBalanceUpdates' => true,
        'pushNewCharges' => true,
        'pushPartnerAlerts' => true
      )
    end
  end
end
