require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::EditRule do
  let(:account) { create(:account) }
  let(:user) { account.users.first }
  let!(:rel) do
    Relationship.create_couple(user: user, partner: account.users.last)
  end
  let(:category) do
    create(:category, name: 'test', grouping: 'spend', relationship: rel)
  end
  let(:new_category) do
    create(:category, name: 'test2', grouping: 'spend', relationship: rel)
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

  let(:context) { { current_user: user } }
  let(:subject) do
    described_class.new(object: nil, field: nil, context: context)
  end
  let(:resolve) { subject.resolve(id: rule.id, new_result: new_category.id) }

  describe '#resolve' do
    it 'requires arguments' do
      expect { subject.resolve }.to raise_error ArgumentError
      expect { resolve }.to_not raise_error
    end

    context 'without a logged in user' do
      let(:context) { { current_user: nil } }

      it 'returns an error' do
        expect(resolve).to eq OpenStruct.new(
             rule: nil,
             errors: [
               { path: %w[attributes user], message: 'must be signed in' }
             ]
           )
      end
    end

    context 'with a logged in user' do
      it 'returns an error if the rule cant be found' do
        expect(subject.resolve(id: 1234, new_result: '1234')).to eq OpenStruct
             .new(
             rule: nil,
             errors: [
               { path: %w[attributes id], message: 'could not be found' }
             ]
           )
      end

      it 'returns an error if the rules doesnt belong to the user' do
        rule.update!(creator: create(:user))
        expect(resolve).to eq OpenStruct.new(
             rule: nil,
             errors: [
               { path: %w[attributes id], message: 'could not be found' }
             ]
           )
      end

      it 'updates the rule if valid' do
        expect(rule.effect).to eq({ 'category_id' => category.id })
        result = resolve
        expect(result.rule.id).to_not eq rule.id
        expect(result.rule.account_ids).to eq rule.account_ids
        expect(result.rule.creator).to eq user
        expect(result.rule.source).to eq rule.source
        expect(result.rule.deactivated_at).to eq nil
        expect(result.rule.name_criteria).to eq rule.name_criteria
        expect(result.rule.name_match_type).to eq rule.name_match_type
        expect(result.rule.rule_type).to eq rule.rule_type
        expect(result.rule.effect).to eq({ 'category_id' => new_category.id })
        expect(result.errors).to eq []
      end
    end
  end

  describe 'integration' do
    let(:mutation_string) do
      <<-GRAPHQL
      mutation editRule($input: EditRuleInput!) {
        editRule(input: $input) {
          rule {
            id
            effect {
              affectedField
              result
            }
          }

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
        variables: { input: { id: rule.id, new_result: new_category.id } },
        context: context
      )
    end

    it 'should return the expected response' do
      result = response.data.dig('editRule', 'rule')
      expect(result['id']).to_not eq rule.id.to_s
      expect(result['effect']).to eq(
        { 'affectedField' => 'category_id', 'result' => new_category.id.to_s }
      )
    end
  end
end
