require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::Admin::RecurringItemStreams do
  let(:admin) { create(:admin) }
  let!(:account) { create :account }
  let!(:stream) do
    create(
      :recurring_item_stream,
      source: account,
      flow: RecurringItemStreams::Paychecks::FLOW
    )
  end
  let(:ctx) { { current_admin: admin } }
  subject { described_class.new(object: nil, context: ctx, field: nil) }

  describe '#resolve' do
    it 'returns expected result' do
      expect(subject.resolve(account_id: [account.id])).to eq [stream]
    end
  end

  describe 'integration' do
    let(:query_string) { <<-GRAPHQL }
      query adminRecurringItemStreams($accountId: ID!) {
        adminRecurringItemStreams(accountId: $accountId) {
          id
          archivedAt
          averageAmountInCents
          category
          createdAt
          description
          firstDate
          flow
          frequency
          isActive
          lastAmountInCents
          lastDate
          merchantName
          promotedAt
          sourceType
          sourceId
          result {
            ... on Automation {
              id
            }
            ... on Bill {
              id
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

      expect(response.data['adminRecurringItemStreams']).to(
        eq(
          [
            {
              'archivedAt' => nil,
              'averageAmountInCents' => nil,
              'category' => '',
              'createdAt' => stream.reload.created_at.iso8601,
              'description' => 'Recurring',
              'firstDate' => nil,
              'flow' => 'paycheck',
              'frequency' => nil,
              'id' => stream.id.to_s,
              'isActive' => true,
              'lastAmountInCents' => 1_000_000,
              'lastDate' => nil,
              'merchantName' => 'Recurring',
              'promotedAt' => nil,
              'result' => nil,
              'sourceId' => account.id.to_s,
              'sourceType' => 'Account'
            }
          ]
        )
      )
    end
  end
end
