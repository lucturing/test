require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::Automation do
  let(:user) { create :user }
  let!(:account) { create :account, owners: [user] }
  let(:zeta_pay_account) do
    create :account, :individual, zeta_pay_eligible: true
  end
  let!(:zeta_payee) do
    zeta_pay_account
      .users
      .first
      .tap { |u| create :zeta_tag, user: u, name: 'meeple-morps' }
  end
  let(:counterparty) { create :counterparty, creator: user }
  let(:goal) { create :goal, creator: user, account: account }
  let!(:automation) do
    create :automation,
           account: account,
           creator: user,
           amount_in_cents: 1000_00,
           starts_on: Date.current,
           frequency: 'monthly',
           day_one: 1,
           name: 'lol'
  end
  let!(:automation_rule) do
    create(:automation_rule, automation: automation, automation_cycle: 'a')
      .tap do |pr|
      pr.automation_disbursements.create(
        [
          { target: account, amount_in_cents: 100_00 },
          {
            target: zeta_pay_account,
            amount_in_cents: 2_00,
            transfer_context: 'zeta_pay',
            zeta_payee_id: zeta_payee.id
          },
          { target: counterparty, amount_in_cents: 1_00 },
          { target: goal, amount_in_cents: 10_00 }
        ]
      )
    end
  end

  let(:ctx) { { current_user: user } }

  subject { described_class.new(object: nil, context: ctx, field: nil) }

  describe '#resolve' do
    it 'returns expected result' do
      expect(subject.resolve(id: automation.id)).to eq automation
    end
  end

  describe 'integration' do
    let(:query_string) { <<-GRAPHQL }
      query paycheck($id: ID!) {
        paycheck(id: $id) {
          id
          amountInCents
          dayOne
          dayTwo
          frequency
          name
          startsOn
          accountId
          creatorId
          ownerId
          recurringItemStreamId
          source {
            ... on RecurringTransfer {
              fromType
              from {
                ... on Counterparty {
                  id
                  transferrableType
                  creator { id }
                  name
                }
              }
            }
          }
          paycheckRules {
            id
            paycheckCycle
            disbursements {
              toId
              toType
              amountInCents
              name
              transferContext
              zetaPayeeId
            }
          }
        }
      }
    GRAPHQL

    let(:response) do
      query(query_string, variables: { id: automation.id }, context: ctx)
    end
    it 'should return the expected response' do
      puts response.errors unless response.errors.blank?

      expect(response.data['paycheck'].except('paycheckRules')).to(
        eq(
          {
            'id' => automation.id.to_s,
            'amountInCents' => 1000_00,
            'dayOne' => 1,
            'dayTwo' => 15,
            'frequency' => 'monthly',
            'name' => 'lol',
            'startsOn' => automation.next_predicted_date.iso8601,
            'accountId' => account.id.to_s,
            'creatorId' => user.id.to_s,
            'ownerId' => nil,
            'recurringItemStreamId' => nil,
            'source' => nil
          }
        )
      )

      expect(
        response.data['paycheck']['paycheckRules'].first['disbursements']
      ).to match_array(
        [
          {
            'amountInCents' => 10_000,
            'toId' => account.id.to_s,
            'toType' => 'Account',
            'name' => "#{user.first_name.possessive} Zeta account",
            'transferContext' => 'transfer',
            'zetaPayeeId' => nil
          },
          {
            'amountInCents' => 200,
            'toId' => zeta_pay_account.id.to_s,
            'toType' => 'Account',
            'name' => '$meeple-morps',
            'transferContext' => 'zeta_pay',
            'zetaPayeeId' => zeta_payee.id.to_s
          },
          {
            'amountInCents' => 100,
            'toId' => counterparty.id.to_s,
            'toType' => 'Counterparty',
            'name' => counterparty.name,
            'transferContext' => 'transfer',
            'zetaPayeeId' => nil
          },
          {
            'amountInCents' => 1000,
            'toId' => goal.id.to_s,
            'toType' => 'Goal',
            'name' => goal.nickname,
            'transferContext' => 'transfer',
            'zetaPayeeId' => nil
          }
        ]
      )
    end
  end
end
