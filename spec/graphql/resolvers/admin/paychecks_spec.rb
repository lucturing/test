require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::Admin::Paychecks do
  let(:admin) { create(:admin) }
  let!(:account) { create :account }
  let!(:paycheck) do
    create :paycheck,
           account: account,
           creator: account.users.first,
           amount_in_cents: 1000_00,
           starts_on: Date.current,
           frequency: 'monthly',
           day_one: 1,
           name: 'lol'
  end
  let!(:paycheck_rule) do
    create :paycheck_rule,
           paycheck: paycheck,
           paycheck_cycle: 'a',
           disbursements: [
             { to_id: account.id, to_type: 'Account', amount_in_cents: 100_00 }
           ]
  end

  let(:ctx) { { current_admin: admin } }

  subject { described_class.new(object: nil, context: ctx, field: nil) }

  describe '#resolve' do
    it 'returns expected result' do
      expect(subject.resolve(account_id: [account.id])).to eq [paycheck]
    end
  end

  describe 'integration' do
    let(:query_string) { <<-GRAPHQL }
      query adminPaychecks($accountId: ID!) {
        adminPaychecks(accountId: $accountId) {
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

      expect(response.data['adminPaychecks']).to(
        eq(
          [
            {
              'id' => paycheck.id.to_s,
              'amountInCents' => 1000_00,
              'dayOne' => 1,
              'dayTwo' => 15,
              'frequency' => 'monthly',
              'name' => 'lol',
              'startsOn' => paycheck.starts_on.iso8601,
              'accountId' => account.id.to_s,
              'creatorId' => account.users.first.id.to_s,
              'ownerId' => nil,
              'recurringItemStreamId' => nil,
              'paycheckRules' => [
                {
                  'disbursements' => [
                    {
                      'amountInCents' => 10_000,
                      'toId' => account.id.to_s,
                      'toType' => 'Account'
                    }
                  ],
                  'id' => paycheck_rule.id.to_s,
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
