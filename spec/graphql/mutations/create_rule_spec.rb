require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::CreateRule do
  let(:account) { create(:account) }
  let(:user) { account.users.first }
  let!(:rel) do
    Relationship.create_couple(user: user, partner: account.users.last)
  end
  let(:category) do
    create(:category, name: 'test', grouping: 'spend', relationship: rel)
  end
  let(:tx) { create(:tran, account: account, category_id: category.id) }

  let(:rule_type) { 'category' }
  let(:context) { { current_user: user } }
  let(:subject) do
    described_class.new(object: nil, field: nil, context: context)
  end
  let(:resolve) do
    subject.resolve(transaction_id: tx.id, rule_type: 'category')
  end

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
      it 'returns an error if the transaction cant be found' do
        expect(
          subject.resolve(transaction_id: 1234, rule_type: 'category')
        ).to eq OpenStruct.new(
             rule: nil,
             errors: [
               {
                 path: %w[attributes transactionId],
                 message: 'must be a valid transaction for rules'
               }
             ]
           )
      end

      it 'returns an error if the creator encounters an error' do
        tx.update(goal_id: 1234)
        result =
          subject.resolve(transaction_id: tx.id, rule_type: 'spend_from_goal')
        expect(result.rule).to eq nil
        expect(result.errors).to eq [
             { path: %w[attributes goalId], message: 'Must be an active goal' }
           ]
      end

      context 'category rule' do
        it 'creates a category based rule' do
          result = resolve
          expect(result.errors).to eq []
          expect(result.rule.id).to_not eq nil
          expect(result.rule.rule_type).to eq 'category'
          expect(result.rule.source).to eq tx
        end
      end

      context 'bill rule' do
        let(:bcp) do
          create(
            :bill_counterparty,
            name: 'test vendor',
            creator: user,
            account: account
          )
        end
        let(:bill) do
          create(
            :bill,
            creator: user,
            day_one: Date.current.day,
            frequency: 'monthly',
            bill_counterparty: bcp,
            starts_on: Date.current,
            account: account
          )
        end
        let(:bp) { bill.bill_payments.first }
        let(:resolve) do
          subject.resolve(transaction_id: tx.id, rule_type: 'spend_from_bill')
        end

        before { tx.update(bill_payment_id: bp.id) }

        it 'creates a bill based rule' do
          result = resolve
          expect(result.errors).to eq []
          expect(result.rule.id).to_not eq nil
          expect(result.rule.rule_type).to eq 'spend_from_bill'
          expect(result.rule.source).to eq tx
        end
      end

      context 'goal rule' do
        let(:goal) { create(:goal, creator: user, account: account) }
        let(:resolve) do
          subject.resolve(transaction_id: tx.id, rule_type: 'spend_from_goal')
        end
        before { tx.update(goal_id: goal.id) }

        it 'creates a goal based rule' do
          result = resolve
          expect(result.errors).to eq []
          expect(result.rule.id).to_not eq nil
          expect(result.rule.rule_type).to eq 'spend_from_goal'
          expect(result.rule.source).to eq tx
        end
      end
    end
  end

  describe 'integration' do
    let(:mutation_string) { <<-GRAPHQL }
      mutation createRule($input: CreateRuleInput!) {
        createRule(input: $input) {
          rule {
            id
            accountIds
            accounts {
              id
            }
            createdAt
            creator {
              id
            }
            deactivatedAt
            effect {
              affectedField
              result
              resultObject {
                ... on Bill {
                  id
                }
                ... on Category {
                  id
                  name
                }
                ... on Goal {
                  id
                }
              }
            }
            nameCriteria
            nameMatchType
            ruleType
            source {
              ... on Transaction {
                id
              }
            }
            updatedAt
          }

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
            transaction_id: tx.id,
            rule_type: 'category'
          }
        },
        context: context
      )
    end

    it 'should return the expected response' do
      rule = response.data.dig('createRule', 'rule')
      expect(rule['id']).to_not eq nil
      expect(rule['accountIds']).to eq [account.id.to_s]
      expect(rule['accounts']).to eq [{ 'id' => account.id.to_s }]
      expect(rule['createdAt']).to_not eq nil
      expect(rule['creator']['id']).to eq user.id.to_s
      expect(rule['deactivatedAt']).to eq nil
      expect(rule['effect']).to eq(
        {
          'affectedField' => 'category_id',
          'result' => category.id.to_s,
          'resultObject' => {
            'id' => category.id.to_s,
            'name' => category.name
          }
        }
      )
      expect(rule['nameCriteria']).to eq tx.name.downcase
      expect(rule['nameMatchType']).to eq 'regexp'
      expect(rule['source']).to eq({ 'id' => tx.id.to_s })
      expect(rule['updatedAt']).to_not eq nil
    end
  end
end
