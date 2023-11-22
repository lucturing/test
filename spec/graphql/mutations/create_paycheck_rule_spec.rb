require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::CreatePaycheckRule do
  let(:user) { create :user }
  let!(:account) { create :account, :with_limits, owners: [user] }
  let(:automation) { create(:automation, account: account) }
  let(:cp) { create(:counterparty, :ach, creator: user) }
  let(:goal) { create(:goal, account: account) }
  let(:disbursements) do
    [
      { to_id: goal.id, to_type: 'Goal', amount_in_cents: 10_00, priority: 1 },
      {
        to_id: cp.id,
        to_type: 'Counterparty',
        amount_in_cents: 9999_99,
        priority: 2
      }
    ]
  end
  let(:ctx) { { current_user: user } }

  subject { described_class.new(object: nil, context: ctx, field: nil) }

  describe '#resolve' do
    it 'creates the paycheck rule' do
      result =
        subject.resolve(
          paycheck_id: automation.id,
          disbursements: disbursements
        )
      expect(result.errors).to eq []
      expect(
        result
          .paycheck_rule
          .automation_disbursements
          .map { |d|
            {
              to_id: d.target_id,
              to_type: d.target_type,
              amount_in_cents: d.amount_in_cents,
              priority: d.priority
            }
          }
      ).to eq disbursements
    end

    it 'returns errors if the creator has them' do
      result =
        subject.resolve(
          paycheck_id: automation.id,
          disbursements: [
            {
              to_id: cp.id,
              to_type: 'Counterparty',
              amount_in_cents: 30_000_00
            }
          ]
        )
      expect(result.errors).to eq(
        [
          {
            path: %w[attributes amountInCents],
            message:
              'Sorry, this is over your automation transfer limit of $10,000.00.'
          }
        ]
      )
      expect(result.paycheck_rule).to eq nil
    end
  end

  describe 'integration' do
    let(:query_string) { <<-GRAPHQL }
      mutation createPaycheckRule($input: CreatePaycheckRuleInput!) {
        createPaycheckRule(input: $input) {
          paycheckRule {
            id
            disbursements {
              toId
              toType
              amountInCents
            }
          }
          errors {
            message
          }
        }
      }
    GRAPHQL

    let(:response) do
      mutation(
        query_string,
        variables: {
          input: {
            paycheck_id: automation.id,
            disbursements: disbursements
          }
        },
        context: ctx
      )
    end
    it 'should return the expected response' do
      puts response.errors unless response.errors.blank?
      expect(
        response.data['createPaycheckRule']['paycheckRule']['id']
      ).to_not eq nil
      expect(response.data['createPaycheckRule']['errors']).to be_empty
      expect(
        response.data['createPaycheckRule']['paycheckRule']['disbursements']
      ).to match_array [
                    {
                      toId: cp.id.to_s,
                      toType: 'Counterparty',
                      amountInCents: 9999_99
                    },
                    { toId: goal.id.to_s, toType: 'Goal', amountInCents: 10_00 }
                  ].map(&:stringify_keys)
    end
  end
end
