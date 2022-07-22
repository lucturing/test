require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::Recommendations do
  let!(:account) { create(:account) }
  let!(:user) { account.users.first }
  let!(:team) { create :team, members: account.users, accounts: [account] }

  let(:context) { { current_user: user } }

  let(:subject) do
    described_class.new(object: nil, context: context, field: nil)
  end

  describe '#resolve' do
    context 'without an authenticated user' do
      it 'returns an empty response' do
        expect(
          described_class
            .new(object: nil, context: {}, field: nil)
            .resolve(team_id: team.id)
        ).to eq nil
      end
    end

    context 'with an authenticated user' do
      it 'returns all the features gated by account' do
        expect(subject.resolve(team_id: team.id)).to eq ::Recommendation
             .all_for_team(team: team)
      end
    end
  end

  describe 'integration' do
    let(:query_type) { 'currentUser' }
    let(:query_string) { <<-GRAPHQL }
        query recommendations($teamId: ID!) {
          recommendations(teamId: $teamId) {
            title
            body
            ctaLocation
            imgUrl
            backgroundColor
            position
          }
        }
      GRAPHQL

    context 'recommendation type' do
      let(:response) do
        query(query_string, variables: { teamId: team.id }, context: context)
      end

      it 'should return the expected response' do
        expect(response.data.dig('recommendations')).to eq(
          [
            {
              'title' => 'Need a little help?',
              'body' =>
                'Tap here to schedule a 1:1 session with your Concierge',
              'ctaLocation' => 'new_message',
              'imgUrl' => 'some_cloudfront_link_i_am_a_placeholder_string',
              'backgroundColor' => '#B0E6F2',
              'position' => 3
            },
            {
              'title' => 'Want to stay in sync?',
              'body' =>
                'Tap here to turn on push notifications to stay up-to-date on your account.',
              'ctaLocation' => 'settings',
              'imgUrl' => 'some_cloudfront_link_i_am_a_placeholder_string',
              'backgroundColor' => '#B0E6F2',
              'position' => 2
            },
            {
              'title' => 'Start a savings challenge!',
              'body' =>
                'Tap here to schedule a 1:1 session with your Concierge',
              'ctaLocation' => 'new_message',
              'imgUrl' => 'some_cloudfront_link_i_am_a_placeholder_string',
              'backgroundColor' => '#B0E6F2',
              'position' => 4
            }
          ]
        )
      end
    end
  end
end
