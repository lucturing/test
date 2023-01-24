require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::Admin::AdminCategoryTrackings do
  let(:admin) { create(:admin) }
  let(:account) { create(:account) }
  let(:user) { account.users.first }
  let(:category) { account.team.categories.first }
  let!(:month_tracking) do
    category.category_trackings.create(
      creator: user,
      last_editor: user,
      amount_in_cents: 100,
      scope: 'month'
    )
  end
  let!(:week_tracking) do
    category.category_trackings.create(
      creator: user,
      last_editor: user,
      amount_in_cents: 20,
      scope: 'week'
    )
  end

  let(:context) { { current_admin: admin } }
  let(:subject) do
    described_class.new(object: nil, context: context, field: nil)
  end

  describe '#resolve' do
    context 'without an authenticated admin' do
      it 'returns an empty response' do
        expect(
          described_class
            .new(object: nil, context: {}, field: nil)
            .resolve(user_id: user.id)
            .count
        ).to eq 0
      end
    end

    context 'with an authenticated admin' do
      it 'returns the trackings for the user' do
        expect(
          subject.resolve(user_id: user.id, team_id: account.team.id).to_a
        ).to match_array [month_tracking, week_tracking]
      end
    end
  end

  describe 'integration' do
    let(:query_string) { <<-GRAPHQL }
        query adminCategoryTrackings($userId: ID!, $teamId: ID) {
          adminCategoryTrackings(userId: $userId, teamId: $teamId) {
            id
            amountInCents
            category {
              id
              name
            }
          }
        }
      GRAPHQL

    context 'category trackings type' do
      let(:response) do
        query(
          query_string,
          variables: {
            user_id: user.id,
            team_id: account.team.id
          },
          context: context
        )
      end

      it 'should return the expected response' do
        expect(response.data['adminCategoryTrackings'][0]).to eq(
          {
            'id' => month_tracking.id.to_s,
            'amountInCents' => month_tracking.amount_in_cents,
            'category' => {
              'id' => category.id.to_s,
              'name' => category.name
            }
          }
        )
      end
    end
  end
end
