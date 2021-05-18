require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::Admin::ArchiveRule do
  let(:account) { create(:account) }
  let(:admin) { create(:admin) }
  let(:user) { account.users.first }
  let!(:rel) do
    Relationship.create_couple(user: user, partner: account.users.last)
  end
  let(:category) do
    create(:category, name: 'test', grouping: 'spend', relationship: rel)
  end
  let(:tx) { create(:tran, account: account, category_id: category.id) }
  let(:rule) do
    create(
      :rule,
      account_ids: [account.id],
      creator: user,
      source: tx,
      effect: { 'category_id' => category.id }
    )
  end

  let(:context) { { current_admin: admin } }
  let(:subject) do
    described_class.new(object: nil, field: nil, context: context)
  end
  let(:resolve) { subject.resolve(id: rule.id) }

  describe '#resolve' do
    it 'requires arguments' do
      expect { subject.resolve }.to raise_error ArgumentError
      expect { resolve }.to_not raise_error
    end

    context 'without a logged in admin' do
      let(:context) { { current_admin: nil } }

      it 'returns an error' do
        expect(resolve).to eq OpenStruct.new(
             rule: nil,
             ok: false,
             errors: [
               { path: %w[attributes admin], message: 'must be signed in' }
             ]
           )
      end
    end

    context 'with a logged in admin' do
      it 'returns an error if the rule cant be found' do
        expect(subject.resolve(id: 1938)).to eq OpenStruct.new(
             rule: nil,
             ok: false,
             errors: [
               { path: %w[attributes id], message: 'could not be found' }
             ]
           )
      end

      it 'archives the rule if valid' do
        result = resolve
        expect(result.ok).to eq true
        expect(result.rule.deactivated_at).to_not eq nil
        expect(result.errors).to eq []
      end
    end
  end

  describe 'integration' do
    let(:mutation_string) do
      <<-GRAPHQL
      mutation adminArchiveRule($input: ArchiveRuleInput!) {
        adminArchiveRule(input: $input) {
          rule {
            id
            deactivatedAt
          }

          ok

          errors {
            path
            message
          }
        }
      }
      GRAPHQL
    end

    let(:response) do
      mutation(
        mutation_string,
        variables: { input: { id: rule.id } }, context: context
      )
    end

    it 'should return the expected response' do
      result = response.data.dig('adminArchiveRule', 'rule')
      expect(result['id']).to eq rule.id.to_s
      expect(result['deactivatedAt']).to_not eq nil
    end
  end
end
