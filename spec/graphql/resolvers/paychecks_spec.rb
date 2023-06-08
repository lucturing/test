require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::Paychecks do
  let(:user) { create :user }
  let!(:account) { create :account, owners: [user] }
  let!(:paycheck) do
    create :paycheck,
           account: account,
           creator: user,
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

  let(:ctx) { { current_user: user } }

  subject { described_class.new(object: nil, context: ctx, field: nil) }

  describe '#resolve' do
    it 'returns expected result' do
      expect(subject.resolve(account_ids: [account.id])).to eq [paycheck]
    end
  end

  describe 'integration' do
    let(:query_string) { <<-GRAPHQL }
      query paychecks($accountIds: [ID!]!) {
        paychecks(accountIds: $accountIds) {
          id
          amountInCents
          createdAt
          dayOne
          dayTwo
          frequency
          name
          startsOn
          accountId
          activatedAt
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
      query(query_string, variables: { accountIds: [account.id] }, context: ctx)
    end
    it 'should return the expected response' do
      puts response.errors unless response.errors.blank?

      expect(response.data['paychecks']).to(
        eq(
          [
            {
              'id' => paycheck.id.to_s,
              'amountInCents' => 1000_00,
              'createdAt' => paycheck.reload.created_at.iso8601,
              'dayOne' => 1,
              'dayTwo' => 15,
              'frequency' => 'monthly',
              'name' => 'lol',
              'startsOn' => paycheck.starts_on.iso8601,
              'accountId' => account.id.to_s,
              'activatedAt' => paycheck.activated_at.iso8601,
              'creatorId' => user.id.to_s,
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
