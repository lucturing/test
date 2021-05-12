require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::Admin::AdminRules do
  let(:account) { create(:account) }
  let(:user) { account.users.first }
  let!(:rel) do
    Relationship.create_couple(user: user, partner: account.users.last)
  end
  let(:category) do
    create(:category, name: 'test', grouping: 'spend', relationship: rel)
  end
  let!(:rule) do
    create(
      :rule,
      account_ids: [account.id],
      creator: user,
      source: create(:tran, account: account, category_id: category.id),
      effect: { 'category_id' => category.id }
    )
  end
  let(:admin) { create(:admin) }
  let(:context) { { current_admin: admin } }
  let(:subject) do
    described_class.new(object: nil, field: nil, context: context)
  end
  let(:resolve) { subject.resolve(account_id: account.id) }

  describe '#resolve' do
    context 'without an authenticated admin' do
      it 'returns an empty response' do
        expect(
          described_class.new(object: nil, context: {}, field: nil).resolve(
            account_id: account.id
          ).count
        ).to eq 0
      end
    end

    context 'with an authenticated admin' do
      it 'returns active rules for the account' do
        expect(resolve.to_a).to eq [rule]
      end

      it 'includes inactive rules' do
        rule.update(deactivated_at: Time.current)
        expect(resolve.to_a).to eq [rule]
      end
    end
  end

  describe 'integration' do
    let(:query_string) do
      <<-GRAPHQL
        query adminRules($accountId: ID!) {
          adminRules(accountId: $accountId) {
            id
          }
        }
      GRAPHQL
    end

    context 'rule type' do
      let(:response) do
        query(
          query_string,
          variables: { account_id: account.id }, context: context
        )
      end

      it 'should return the expected response' do
        expect(response.data['adminRules'][0]).to eq(
          { id: rule.id.to_s }.stringify_keys
        )
      end
    end
  end
end
