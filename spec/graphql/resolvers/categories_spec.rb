require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::Categories do
  let(:rel) { create(:relationship) }
  let(:user) { rel.primary_user }
  let!(:account) { create :account, owners: rel.users }
  let(:team) { account.team }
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
            .resolve
            .count
        ).to eq 0
      end
    end

    context 'with an authenticated user' do
      it 'returns categories a user has for their active team' do
        expect(subject.resolve.to_a).to(
          match_array Category.where(team_id: team.id)
        )
      end

      context 'with multiple teams' do
        let!(:other_team) { create(:account, owners: [user]).team }

        it 'returns categories for that team' do
          expect(subject.resolve(team_id: other_team.id).to_a).to(
            match_array Category.where(team_id: other_team.id)
          )
        end
      end
    end
  end

  describe 'integration' do
    let(:query_string) { <<-GRAPHQL }
        query categories {
          categories {
            id
            name
            frequentlyUsed
            grouping
            hashtag
            teamId
            categoryTrackings {
              id
              amountInCents
              scope
              creator {
                id
              }
              lastEditor {
                id
              }
            }
          }
        }
      GRAPHQL

    context 'categories type' do
      let(:response) { query(query_string, variables: {}, context: context) }

      it 'should return the expected response' do
        expected_cat_response =
          Category
            .where(team_id: team.id)
            .map do |cat|
              {
                'id' => cat.id.to_s,
                'name' => cat.name,
                'frequentlyUsed' => false,
                'grouping' => cat.grouping,
                'hashtag' => cat.hashtag,
                'teamId' => team.id.to_s,
                'categoryTrackings' => []
              }
            end
        expect(response.data['categories']).to match_array(
          expected_cat_response
        )
      end
    end
  end
end
