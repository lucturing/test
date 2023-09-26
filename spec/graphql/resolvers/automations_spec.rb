require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::Automations do
  let(:user) { create :user }
  let!(:account) { create :account, owners: [user] }
  let!(:automation) { create :automation, account: account }

  let(:ctx) { { current_user: user } }

  subject { described_class.new(object: nil, context: ctx, field: nil) }

  describe '#resolve' do
    it 'returns expected result' do
      result = subject.resolve(account_ids: [account.id])
      expect(result.paychecks).to eq [automation]
    end
  end

  describe 'integration' do
    let(:query_string) { <<-GRAPHQL }
      query automations($accountIds: [ID!]!) {
        automations(accountIds: $accountIds) {
          automations {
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
            scheduleEditable
            automationRules {
              id
            }
          }
            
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
            automationRules {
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
      expect(response.data['automations']).to(
        eq(
          'paychecks' => [
            {
              'id' => automation.id.to_s,
              'amountInCents' => automation.amount_in_cents,
              'dayOne' => automation.day_one,
              'dayTwo' => automation.day_two,
              'frequency' => automation.frequency,
              'active' => automation.active?,
              'name' => automation.name,
              'startsOn' => automation.next_predicted_date.iso8601,
              'accountId' => automation.account_id.to_s.presence,
              'creatorId' => automation.creator_id.to_s.presence,
              'ownerId' => automation.owner_id.to_s.presence,
              'recurringItemStreamId' =>
                automation.recurring_item_stream_id.to_s.presence,
              'nextPredictedDate' => automation.next_predicted_date.iso8601,
              'automationRules' =>
                automation.automation_rules.map { |pr| { 'id' => pr.id.to_s } }
            }
          ],
          'automations' => [
            {
              'id' => automation.id.to_s,
              'amountInCents' => automation.amount_in_cents,
              'dayOne' => automation.day_one,
              'dayTwo' => automation.day_two,
              'frequency' => automation.frequency,
              'active' => automation.active?,
              'name' => automation.name,
              'startsOn' => automation.next_predicted_date.iso8601,
              'accountId' => automation.account_id.to_s.presence,
              'creatorId' => automation.creator_id.to_s.presence,
              'ownerId' => automation.owner_id.to_s.presence,
              'recurringItemStreamId' =>
                automation.recurring_item_stream_id.to_s.presence,
              'nextPredictedDate' => automation.next_predicted_date.iso8601,
              'scheduleEditable' => automation.is_a?(Paycheck),
              'automationRules' =>
                automation.automation_rules.map { |pr| { 'id' => pr.id.to_s } }
            }
          ],
          'smartBills' => [],
          'errors' => []
        )
      )
    end
  end
end
