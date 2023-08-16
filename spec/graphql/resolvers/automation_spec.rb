require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::Automation do
  let(:user) { create :user }
  let!(:account) { create :account, owners: [user] }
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
          { target: counterparty, amount_in_cents: 100 },
          { target: goal, amount_in_cents: 1000 }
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
          paycheckRules {
            id
            paycheckCycle
            disbursements {
              toId
              toType
              amountInCents
              name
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

      expect(response.data['paycheck']).to(
        eq(
          {
            'id' => automation.id.to_s,
            'amountInCents' => 1000_00,
            'dayOne' => 1,
            'dayTwo' => 15,
            'frequency' => 'monthly',
            'name' => 'lol',
            'startsOn' => automation.starts_on.iso8601,
            'accountId' => account.id.to_s,
            'creatorId' => user.id.to_s,
            'ownerId' => nil,
            'recurringItemStreamId' => nil,
            'paycheckRules' => [
              {
                'disbursements' => [
                  {
                    'amountInCents' => 10_000,
                    'toId' => account.id.to_s,
                    'toType' => 'Account',
                    'name' => "#{user.first_name.possessive} Zeta account"
                  },
                  {
                    'amountInCents' => 100,
                    'toId' => counterparty.id.to_s,
                    'toType' => 'Counterparty',
                    'name' => counterparty.name
                  },
                  {
                    'amountInCents' => 1000,
                    'toId' => goal.id.to_s,
                    'toType' => 'Goal',
                    'name' => goal.nickname
                  }
                ],
                'id' => automation_rule.id.to_s,
                'paycheckCycle' => 'a'
              }
            ]
          }
        )
      )
    end
  end
end
