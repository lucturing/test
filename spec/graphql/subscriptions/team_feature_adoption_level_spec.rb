require 'rails_helper'
include GraphQL::TestHelpers

describe Subscriptions::TeamFeatureAdoptionLevel do
  let!(:user) { create :user, :with_partner }
  let(:partner) { user.onboarding_partner }
  let!(:account) { create(:account, owners: [user, partner]) }
  let(:team) { create :team, members: [user, partner], accounts: [account] }
  let(:context) { { current_user: user } }
  let(:subject) do
    described_class.new(object: nil, context: context, field: nil)
  end

  describe '.subscribe' do
    let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

    context 'with an authenticated user' do
      let(:ctx) { { current_user: user } }

      it 'returns the teams feature adoption level' do
        expect(subject.subscribe(id: team.id)).to have_attributes(
          feature_adoption_level: 'not_funded'
        )
      end

      it 'returns nothing if team is not theirs' do
        other_team = create(:team)
        expect(subject.subscribe(id: other_team.id)).to have_attributes(
          feature_adoption_level: nil
        )
      end
    end

    context 'without an authenticated user' do
      let(:ctx) { { current_user: nil } }

      it 'returns nil' do
        expect(subject.subscribe(id: team.id)).to be_nil
      end
    end
  end

  describe '.update' do
    let(:subscription_update) { true }
    let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

    context 'with an authenticated user' do
      let(:ctx) { { current_user: user } }

      it 'returns accounts a user has' do
        expect(subject.subscribe(id: team.id)).to have_attributes(
          feature_adoption_level: 'not_funded'
        )
      end
    end

    context 'without an authenticated user' do
      let(:ctx) { { current_user: nil } }

      it 'returns nil' do
        expect(subject.update(id: team.id)).to be_nil
      end
    end
  end

  describe 'integration' do
    let(:query_string) { <<-GRAPHQL }
      subscription teamFeatureAdoptionLevel($id: ID!) {
        teamFeatureAdoptionLevel(id: $id) {
          featureAdoptionLevel
        }
      }
      GRAPHQL

    let(:ctx) do
      { current_user: user, channel: MockActionCable::MockChannel.new }
    end

    before do
      MockActionCable.clear_mocks
      allow_any_instance_of(Accounts::BalanceUpdater).to receive(:fetch)
        .and_return(OpenStruct.new(available_balance: 0))
    end

    let(:response) do
      query(query_string, variables: { id: team.id }, context: ctx)
    end

    it 'should return the expected response' do
      expect(response.data).to eq(
        'teamFeatureAdoptionLevel' => {
          'featureAdoptionLevel' => 'not_funded'
        }
      )
    end
  end
end
