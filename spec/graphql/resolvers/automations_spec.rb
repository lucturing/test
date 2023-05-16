require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::Automations do
  let(:user) { create :user }
  let!(:account) { create :account, owners: [user] }
  let!(:paycheck) { create :paycheck, account: account }

  let(:ctx) { { current_user: user } }

  subject { described_class.new(object: nil, context: ctx, field: nil) }

  describe '#resolve' do
    it 'returns expected result' do
      result = subject.resolve(account_ids: [account.id])
      expect(result.paychecks).to eq [paycheck]
    end
  end

  describe 'integration' do
    let(:query_string) { <<-GRAPHQL }
      query automations($accountIds: [ID!]!) {
        automations(accountIds: $accountIds) {
          paychecks {
            id
            amountInCents
            dayOne
            dayTwo
            frequency
            active
            name
            startsOn
            accountId
            creatorId
            ownerId
            recurringItemStreamId
            nextPredictedDate
            paycheckRules {
              id
            }
          }
          smartBills {
            id
          }
          errors {
            message
          }
        }
      }
    GRAPHQL

    let(:response) do
      query(query_string, variables: { accountIds: [account.id] }, context: ctx)
    end
    it 'should return the expected response' do
      puts response.errors unless response.errors.blank?
      expect(response.data['automations']['paychecks']).to(
        eq(
          [
            {
              'id' => paycheck.id.to_s,
              'amountInCents' => paycheck.amount_in_cents,
              'dayOne' => paycheck.day_one,
              'dayTwo' => paycheck.day_two,
              'frequency' => paycheck.frequency,
              'active' => paycheck.active?,
              'name' => paycheck.name,
              'startsOn' => paycheck.starts_on.iso8601,
              'accountId' => paycheck.account_id.to_s.presence,
              'creatorId' => paycheck.creator_id.to_s.presence,
              'ownerId' => paycheck.owner_id.to_s.presence,
              'recurringItemStreamId' =>
                paycheck.recurring_item_stream_id.to_s.presence,
              'nextPredictedDate' => paycheck.next_predicted_date.iso8601,
              'paycheckRules' =>
                paycheck.paycheck_rules.map { |pr| { 'id' => pr.id.to_s } }
            }
          ]
        )
      )
    end
  end
end
