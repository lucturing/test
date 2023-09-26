require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::Admin::Automations do
  let(:admin) { create(:admin) }
  let!(:account) { create :account }
  let!(:automation) do
    create :automation,
           account: account,
           creator: account.users.first,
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
        target: account,
        amount_in_cents: 100_00
      )
    end
  end

  let(:ctx) { { current_admin: admin } }

  subject { described_class.new(object: nil, context: ctx, field: nil) }

  describe '#resolve' do
    it 'returns expected result' do
      expect(subject.resolve(account_id: [account.id])).to eq [automation]
    end
  end

  describe 'integration' do
    let(:query_string) { <<-GRAPHQL }
      query adminAutomations($accountId: ID!) {
        adminAutomations(accountId: $accountId) {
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
          automationType
          sourceId
          sourceType
          automationRules {
            id
            paycheckCycle
            disbursements {
              toId
              toType
              amountInCents
            }
          }
        }
      }
    GRAPHQL

    let(:response) do
      query(query_string, variables: { accountId: account.id }, context: ctx)
    end
    it 'should return the expected response' do
      puts response.errors unless response.errors.blank?

      expect(response.data['adminAutomations']).to(
        eq(
          [
            {
              'id' => automation.id.to_s,
              'amountInCents' => 1000_00,
              'dayOne' => 1,
              'dayTwo' => 15,
              'frequency' => 'monthly',
              'name' => 'lol',
              'startsOn' => automation.next_predicted_date.iso8601,
              'accountId' => account.id.to_s,
              'creatorId' => account.users.first.id.to_s,
              'ownerId' => nil,
              'recurringItemStreamId' => nil,
              'automationType' => 'Paycheck',
              'sourceId' => nil,
              'sourceType' => nil,
              'automationRules' => [
                {
                  'disbursements' => [
                    {
                      'amountInCents' => 10_000,
                      'toId' => account.id.to_s,
                      'toType' => 'Account'
                    }
                  ],
                  'id' => automation_rule.id.to_s,
                  'paycheckCycle' => 'a'
                }
              ]
            }
          ]
        )
      )
    end
  end
end
