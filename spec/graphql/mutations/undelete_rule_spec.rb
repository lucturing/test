require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::UndeleteRule do
  let(:account) { create(:account) }
  let(:user) { account.users.first }
  let!(:rel) do
    Relationship.create_couple(user: user, partner: account.users.last)
  end
  let(:category) do
    create(:category, name: 'test', grouping: 'spend', team: account.team)
  end
  let(:tx) { create(:tran, account: account, category_id: category.id) }
  let(:rule) do
    create(
      :rule,
      account_ids: [account.id],
      creator: user,
      source: tx,
      effect: {
        'category_id' => category.id
      },
      deleted_at: Time.current
    )
  end

  let(:context) { { current_user: user } }
  let(:subject) do
    described_class.new(object: nil, field: nil, context: context)
  end
  let(:resolve) { subject.resolve(id: rule.id) }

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
             ok: false,
             errors: [
               { path: %w[attributes user], message: 'must be signed in' }
             ]
           )
      end
    end

    context 'with a logged in user' do
      it 'returns an error if the rule cant be found' do
        expect(subject.resolve(id: 1234)).to eq OpenStruct.new(
             rule: nil,
             ok: false,
             errors: [
               { path: %w[attributes id], message: 'could not be found' }
             ]
           )
      end

      it 'returns an error if the rule doesnt belong to the user' do
        rule.update!(creator: create(:user))
        expect(resolve).to eq OpenStruct.new(
             rule: nil,
             ok: false,
             errors: [
               { path: %w[attributes id], message: 'could not be found' }
             ]
           )
      end

      it 'unarchives the rule if valid' do
        expect(rule.deleted_at).to_not eq nil
        result = resolve
        expect(result.ok).to eq true
        expect(result.rule.deleted_at).to eq nil
        expect(result.errors).to eq []
        expect(rule.reload.deleted_at).to eq nil
      end
    end
  end

  describe 'integration' do
    let(:mutation_string) { <<-GRAPHQL }
      mutation undeleteRule($input: UndeleteRuleInput!) {
        undeleteRule(input: $input) {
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

    let(:response) do
      mutation(
        mutation_string,
        variables: {
          input: {
            id: rule.id
          }
        },
        context: context
      )
    end

    it 'should return the expected response' do
      result = response.data.dig('undeleteRule', 'rule')
      expect(result['id']).to eq rule.id.to_s
      expect(result['deactivatedAt']).to eq nil
    end
  end
end
