require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::Admin::PaydayInstances do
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
  let(:pi) { paycheck_rule.payday_instances.first }

  let(:ctx) { { current_admin: admin } }

  subject { described_class.new(object: nil, context: ctx, field: nil) }

  describe '#resolve' do
    it 'returns expected result' do
      expect(subject.resolve(account_id: [account.id])).to eq [pi]
    end
  end

  describe 'integration' do
    let(:query_string) { <<-GRAPHQL }
      query adminPaydayInstances($accountId: ID!) {
        adminPaydayInstances(accountId: $accountId) {
          id
          amountInCents
          disbursements {
            amountInCents
            toId
            toType
          }
          frequency
          paycheck {
            id
          }
          paycheckId
          paycheckRule {
            id
          }
          paycheckRuleId
          paycheckName
          processedAt
          processOn
          results {
            amountInCents
            to {
              ... on Account {
                id
              }
              ... on Goal {
                id
              }
              ... on BillReserve {
                id
              }
              ... on Counterparty {
                id
              }
            }
            transfer {
              id
              status
              amountInCents
              tpId
            }
            errorMessage
          }
        }
      }
    GRAPHQL

    let(:response) do
      query(query_string, variables: { accountId: account.id }, context: ctx)
    end
    it 'should return the expected response' do
      pi.update(
        results: [
          { to_id: account.id, to_type: 'Account', amount_in_cents: 100_00 }
        ]
      )
      puts response.errors unless response.errors.blank?

      expect(response.data['adminPaydayInstances']).to(
        eq(
          [
            {
              'id' => pi.id.to_s,
              'amountInCents' => 100_00,
              'disbursements' => [
                {
                  'amountInCents' => 100_00,
                  'toId' => account.id.to_s,
                  'toType' => 'Account'
                }
              ],
              'frequency' => 'monthly',
              'paycheck' => {
                'id' => paycheck.id.to_s
              },
              'paycheckId' => paycheck.id.to_s,
              'paycheckRule' => {
                'id' => paycheck_rule.id.to_s
              },
              'paycheckRuleId' => paycheck_rule.id.to_s,
              'paycheckName' => 'lol',
              'processedAt' => nil,
              'processOn' => pi.process_on.iso8601,
              'results' => [
                {
                  'amountInCents' => 100_00,
                  'to' => {
                    'id' => account.id.to_s
                  },
                  'transfer' => nil,
                  'errorMessage' => nil
                }
              ]
            }
          ]
        )
      )
    end
  end
end
