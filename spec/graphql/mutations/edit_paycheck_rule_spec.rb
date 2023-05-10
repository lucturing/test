require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::EditPaycheckRule do
  let(:user) { create :user }
  let!(:account) { create :account, :with_limits, owners: [user] }
  let(:paycheck) { create(:paycheck, account: account) }
  let(:cp) { create(:counterparty, :ach, creator: user) }
  let!(:paycheck_rule) do
    create(
      :paycheck_rule,
      paycheck: paycheck,
      disbursements: [
        { to_id: cp.id, to_type: 'Counterparty', amount_in_cents: 9999_99 }
      ]
    )
  end
  let(:goal) { create(:goal, account: account) }
  let(:updated_disbursements) do
    [
      { to_id: cp.id, to_type: 'Counterparty', amount_in_cents: 9999_99 },
      { to_id: goal.id, to_type: 'Goal', amount_in_cents: 10_00 }
    ]
  end
  let(:ctx) { { current_user: user } }

  subject { described_class.new(object: nil, context: ctx, field: nil) }

  describe '#resolve' do
    it 'edits the paycheck rule' do
      expect(paycheck_rule.disbursements).to eq [
           {
             to_id: cp.id,
             to_type: 'Counterparty',
             amount_in_cents: 9999_99
           }.stringify_keys
         ]
      result =
        subject.resolve(
          id: paycheck_rule.id,
          disbursements: updated_disbursements
        )
      expect(result.errors).to eq []
      expect(result.paycheck_rule.disbursements).to eq updated_disbursements
           .map(&:stringify_keys)
    end

    it 'returns errors if the creator has them' do
      result =
        subject.resolve(
          id: paycheck_rule.id,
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
              "Sorry, this is over your paycheck rule transfer limit for #{paycheck.next_predicted_date.strftime('%m/%d/%Y')}."
          }
        ]
      )
      expect(result.paycheck_rule).to eq nil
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
            id: paycheck_rule.id,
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
      ).to eq paycheck_rule.id.to_s
      expect(response.data['editPaycheckRule']['errors']).to be_empty
      expect(
        response.data['editPaycheckRule']['paycheckRule']['disbursements']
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
