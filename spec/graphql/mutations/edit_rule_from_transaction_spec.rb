require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::EditRuleFromTransaction do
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
  let!(:rule) do
    create(
      :rule,
      account_ids: [account.id],
      creator: user,
      source: tx,
      effect: { 'category_id' => category.id },
      rule_type: 'category'
    )
  end

  let(:context) { { current_user: user } }
  let(:subject) do
    described_class.new(object: nil, field: nil, context: context)
  end
  let(:resolve) do
    subject.resolve(
      transaction_id: tx.id,
      current_rule_type: 'category',
      new_rule_type: 'category'
    )
  end

  before { tx.update(applied_rule_ids: [rule.id]) }

  describe '#resolve' do
    it 'requires arguments' do
      expect { subject.resolve }.to raise_error ArgumentError
      expect { resolve }.to_not raise_error
    end

    context 'without a logged in user' do
      let(:context) { { current_user: nil } }

      it 'returns an error' do
        expect(resolve).to eq OpenStruct.new(
             archived_rule: nil,
             rule: nil,
             errors: [
               { path: %w[attributes user], message: 'must be signed in' }
             ]
           )
      end
    end

    context 'with a logged in user' do
      it 'returns an error if the transaction cant be found' do
        expect(
          subject.resolve(
            transaction_id: 1234,
            current_rule_type: 'category',
            new_rule_type: 'category'
          )
        ).to eq OpenStruct.new(
             archived_rule: nil,
             rule: nil,
             errors: [
               {
                 path: %w[attributes transactionId],
                 message: 'could not be found'
               }
             ]
           )
      end

      it 'returns an error if the rule cant be found' do
        tx.update(applied_rule_ids: [])
        expect(
          subject.resolve(
            transaction_id: tx.id,
            current_rule_type: 'category',
            new_rule_type: 'category'
          )
        ).to eq OpenStruct.new(
             archived_rule: nil,
             rule: nil,
             errors: [
               {
                 path: %w[attributes ruleType],
                 message: 'could not be found for the transaction'
               }
             ]
           )
      end

      it 'returns an error if the rules doesnt belong to the user' do
        rule.update!(creator: create(:user))
        expect(resolve).to eq OpenStruct.new(
             archived_rule: nil,
             rule: nil,
             errors: [
               {
                 path: %w[attributes ruleType],
                 message: 'could not be found for the transaction'
               }
             ]
           )
      end

      it 'replaces the rule if valid' do
        result = resolve
        expect(result.archived_rule).to eq rule.reload
        expect(result.rule.id).to_not eq rule.id
        expect(result.errors).to eq []
      end

      it 'allows changing the rule type to a new type' do
        goal = create(:goal, account: account, creator: user, users: [user])
        tx.update(goal_id: goal.id)
        result =
          subject.resolve(
            transaction_id: tx.id,
            current_rule_type: 'category',
            new_rule_type: 'spend_from_goal'
          )
        expect(result.rule.id).to_not eq rule.id
        expect(result.rule.rule_type).to eq 'spend_from_goal'
      end

      it 'returns an error if the new type conflicts with another rule' do
        existing =
          Rules::Creator.new(tx: tx, rule_type: 'category', user: user).create
        goal = create(:goal, account: account, creator: user, users: [user])
        tx.update(goal_id: goal.id)
        result =
          subject.resolve(
            transaction_id: tx.id,
            current_rule_type: 'spend_from_goal',
            new_rule_type: 'category'
          )
        expect(result.rule).to eq nil
        expect(result.archived_rule).to eq nil
        expect(result.errors).to eq [
             {
               path: %w[attributes newRuleType],
               message:
                 "A category rule already exists for the name #{
                   tx.name
                 } for this account."
             }
           ]
      end
    end

    it 'doesnt return an error when updating the existing rule' do
      goal = create(:goal, account: account, creator: user, users: [user])
      tx.update(goal_id: goal.id)
      result =
        subject.resolve(
          transaction_id: tx.id,
          current_rule_type: 'category',
          new_rule_type: 'category'
        )
      expect(result.rule).to_not eq nil
      expect(result.archived_rule).to eq rule
      expect(result.errors).to eq []
    end
  end

  describe 'integration' do
    let(:mutation_string) do
      <<-GRAPHQL
      mutation editRuleFromTransaction($input: EditRuleFromTransactionInput!) {
        editRuleFromTransaction(input: $input) {
          rule {
            id
            deactivatedAt
          }

          archivedRule {
            id
            deactivatedAt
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
        variables: {
          input: {
            transaction_id: tx.id,
            current_rule_type: 'category',
            new_rule_type: 'category'
          }
        },
        context: context
      )
    end

    it 'should return the expected response' do
      result = response.data.dig('editRuleFromTransaction', 'rule')
      expect(result['id']).to_not eq rule.id.to_s
      expect(result['deactivatedAt']).to eq nil

      old_rule = response.data.dig('editRuleFromTransaction', 'archivedRule')
      expect(old_rule['id']).to eq rule.id.to_s
      expect(old_rule['deactivatedAt']).to_not eq nil
    end
  end
end
