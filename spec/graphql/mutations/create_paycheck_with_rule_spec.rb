require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::CreatePaycheckWithRule do
  let(:user) { create(:user, :with_partner, :with_account) }
  let(:account) { user.accounts.first }
  let!(:goal) { create(:goal, account: account, balance_in_cents: 101_00) }
  let(:ctx) { { current_user: user } }
  let(:params) do
    {
      account_id: account.id,
      name: 'Cache Money',
      amount_in_cents: 1000_00,
      starts_on: Date.current.iso8601,
      frequency: 'every_other_week',
      day_one: 1,
      recurring_stream_id: nil,
      disbursements: [
        { to_id: goal.id, to_type: 'Goal', amount_in_cents: 10_00 }
      ]
    }
  end

  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

  describe '#resolve' do
    context 'without an authenticated user' do
      let(:ctx) { {} }

      it 'returns an error response' do
        expect(subject.resolve(**params)).to have_attributes(
          errors: [{ path: %w[attributes user], message: 'must be signed in' }]
        )
      end
    end

    context 'with an authenticated user' do
      it 'returns the expected response if successful' do
        expect(subject.resolve(**params)).to have_attributes(errors: [])
      end
    end

    context 'replacing an existing paycheck' do
      let!(:existing_paycheck) do
        create(:automation, account: account, name: 'Old Paycheck')
      end

      it 'creates a new paycheck and deletes the old one' do
        expect {
          subject.resolve(
            **params,
            paycheck_id_to_replace: existing_paycheck.id
          )
        }.to change(Paycheck, :count).by(1)
        expect(Paycheck.last.name).to eq('Cache Money')
        expect(Paycheck.last.deleted_at).to be_nil
        expect(existing_paycheck.reload.deleted_at).not_to be_nil
      end
    end
  end

  describe 'integration' do
    let(:gql_string) { <<-GRAPHQL }
      mutation createPaycheckWithRule($input: CreatePaycheckWithRuleInput!) {
        createPaycheckWithRule(input: $input) {
          paycheck {
            id
            name
            startsOn
            amountInCents
            frequency
            dayOne
            dayTwo
            paycheckRules {
              id
              paycheckCycle
              disbursements {
                toId
                toType
                amountInCents
              }
            }
          }
          errors { 
            path
            message
          }
        }
      }
    GRAPHQL

    let(:response) do
      mutation(gql_string, variables: { input: params }, context: ctx)
    end

    it 'should return the expected response' do
      expect(response.data['createPaycheckWithRule']).to match(
        'paycheck' => {
          'id' => Paycheck.last.id.to_s,
          'name' => 'Cache Money',
          'startsOn' => Paycheck.last.next_predicted_date.iso8601,
          'amountInCents' => 1000_00,
          'frequency' => 'every_other_week',
          'dayOne' => 1,
          'dayTwo' => nil,
          'paycheckRules' => [
            {
              'id' => AutomationRule.last.id.to_s,
              'paycheckCycle' => AutomationRule::DEFAULT_AUTOMATION_CYCLE,
              'disbursements' => [
                {
                  'toId' => goal.id.to_s,
                  'toType' => 'Goal',
                  'amountInCents' => 10_00
                }
              ]
            }
          ]
        },
        'errors' => []
      )
    end
  end
end
