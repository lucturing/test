require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::EditPaycheckRule do
  let(:user) { create :user }
  let!(:account) { create :account, :with_limits, owners: [user] }
  let(:automation) { create(:automation, account:) }
  let(:cp) { create(:counterparty, :ach, creator: user) }
  let!(:automation_rule) do
    create(:automation_rule, automation:).tap do |pr|
      pr.automation_disbursements.create(target: cp, amount_in_cents: 999_99)
    end
  end
  let(:goal) { create(:goal, account:) }
  let(:updated_disbursements) do
    [
      { to_id: goal.id, to_type: 'Goal', amount_in_cents: 10_00, priority: 1 },
      {
        to_id: cp.id,
        to_type: 'Counterparty',
        amount_in_cents: 999_99,
        priority: 2
      }
    ]
  end
  let(:ctx) { { current_user: user } }

  subject { described_class.new(object: nil, context: ctx, field: nil) }

  describe '#resolve' do
    it 'edits the automation rule', :aggregate_failures do
      expect(automation_rule.disbursements.first).to have_attributes(
        target_id: cp.id,
        target_type: 'Counterparty',
        amount_in_cents: 999_99,
        lunchlady_estimated_amount_in_cents: 999_99,
        transfer_context: 'transfer',
        zeta_payee_id: nil,
        zeta_payee: nil,
        priority: 0
      )
      expect(automation_rule.disbursements.count).to eq 1

      result =
        subject.resolve(
          id: automation_rule.id,
          disbursements: updated_disbursements
        )
      expect(result.errors).to eq []
      expect(result.automation_rule.disbursements.first).to have_attributes(
        target_id: goal.id,
        target_type: 'Goal',
        transfer_context: 'transfer',
        zeta_payee_id: nil,
        zeta_payee: nil,
        lunchlady_estimated_amount_in_cents: 10_00,
        priority: 1
      )
      expect(result.automation_rule.disbursements.second).to have_attributes(
        target_id: cp.id,
        target_type: 'Counterparty',
        transfer_context: 'transfer',
        zeta_payee_id: nil,
        zeta_payee: nil,
        lunchlady_estimated_amount_in_cents: 999_99,
        priority: 2
      )
    end

    it 'returns errors if the creator has them' do
      result =
        subject.resolve(
          id: automation_rule.id,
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
      expect(result.automation_rule).to eq nil
    end
  end

  describe 'integration' do
    let(:query_string) { <<-GRAPHQL }
      mutation editPaycheckRule($input: EditPaycheckRuleInput!) {
        editPaycheckRule(input: $input) {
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
            id: automation_rule.id,
            disbursements: updated_disbursements
          }
        },
        context: ctx
      )
    end
    it 'should return the expected response' do
      expected = updated_disbursements.to_a
      puts response.errors unless response.errors.blank?
      expect(
        response.data['editPaycheckRule']['paycheckRule']['id']
      ).to eq automation_rule.id.to_s
      expect(response.data['editPaycheckRule']['errors']).to be_empty
      expect(
        response.data['editPaycheckRule']['paycheckRule']['disbursements']
      ).to match_array [
        {
          toId: cp.id.to_s,
          toType: 'Counterparty',
          amountInCents: 999_99
        },
        { toId: goal.id.to_s, toType: 'Goal', amountInCents: 10_00 }
      ].map(&:stringify_keys)
    end
  end
end
