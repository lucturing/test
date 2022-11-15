require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::Rules do
  let(:account) { create(:account) }
  let(:team) { account.team }
  let(:user) { account.users.first }
  let(:category) do
    create(:category, name: 'test', grouping: 'spend', team: team)
  end
  let(:new_category) do
    create(:category, name: 'test2', grouping: 'spend', team: team)
  end
  let(:tx) { create(:tran, account: account, category_id: category.id) }
  let!(:rule) do
    create(
      :rule,
      account_ids: [account.id],
      creator: user,
      source: tx,
      effect: {
        'category_id' => category.id
      }
    )
  end

  let(:context) { { current_user: user } }
  let(:subject) do
    described_class.new(object: nil, field: nil, context: context)
  end
  let!(:other_account) { create :account, owners: [user] }
  let(:other_team) { other_account.team }
  let(:resolve) { subject.resolve(id: rule.id, new_result: new_category.id) }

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
      it 'returns active rules a user has' do
        expect(subject.resolve.to_a).to eq [rule]
      end

      it 'excludes inactive rules' do
        rule.update(deleted_at: Time.current)
        expect(subject.resolve.to_a).to eq []
      end

      it 'can be filtered by team' do
        expect(subject.resolve(team_id: team.id).to_a).to eq [rule]
        expect(subject.resolve(team_id: other_team.id).to_a).to eq []
      end
    end
  end

  describe 'integration' do
    let(:query_string) { <<-GRAPHQL }
        query rules {
          rules {
            id
          }
        }
      GRAPHQL

    context 'rule type' do
      let(:response) { query(query_string, variables: {}, context: context) }

      it 'should return the expected response' do
        expect(response.data['rules'][0]).to eq(
          { id: rule.id.to_s }.stringify_keys
        )
      end
    end
  end
end
