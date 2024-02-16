require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::Admin::Automation do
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

  let(:automation_instance) { automation.automation_instances.first }

  let(:ctx) { { current_admin: admin } }

  subject { described_class.new(object: nil, context: ctx, field: nil) }

  describe '#resolve' do
    it 'returns expected result' do
      # expect(
      #   subject.resolve(id: automation.id)
      # ).to eq Admins::AutomationPresenter.new(automation_id: automation.id)
    end
  end

  describe 'integration' do
    let(:query_string) { <<-GRAPHQL }
    query adminAutomation($id: ID!) {
      adminAutomation(id: $id) {
        id
        accountId
        activatedAt
        active
        amountInCents
        createdAt
        creatorId
        creatorName
        dayOne
        dayTwo
        deletedAt
        deleterId
        deleterType
        derivedScheduleDates
        frequency
        name
        nextPredictedDate
        startsOn
        ownerId
        ownerName
        recurringItemStreamId
        automationType
        sourceType
        sourceId
        automationRules {
          id
          paycheckCycle
          disbursements {
            amountInCents
            realizedAmountInCents
            fulfillmentStatus
            errorMessage
            toId
            toType
            to {
              ... on BillReserve {
                name: nickname
              }
              ... on Account {
                team {
                  id
                  name
                }
                users {
                  id
                }
              }
              ... on Goal {
                name: nickname
              }
              ... on Counterparty {
                name
                creator { id }
              }
            }
          }
        }
        automationInstances {
          id
          amountInCents
          automationId
          paycheckRuleId
          processedAt
          processOn
          disbursements {
            amountInCents
            realizedAmountInCents
            fulfillmentStatus
            errorMessage
            toId
            toType
            to {
              ... on BillReserve {
                name: nickname
              }
              ... on Account {
                team {
                  id
                  name
                }
                users {
                  id
                }
              }
              ... on Goal {
                name: nickname
              }
              ... on Counterparty {
                name
                creator { id }
              }
            }
          }
          status
          results {
            amountInCents
            realizedAmountInCents
            fulfillmentStatus
            errorMessage
            toId
            toType
            to {
              ... on BillReserve {
                name: nickname
              }
              ... on Account {
                team {
                  id
                  name
                }
                users {
                  id
                }
              }
              ... on Goal {
                name: nickname
              }
              ... on Counterparty {
                name
                creator { id }
              }
            }
            transfer {
              id
            }
          }
          tran {
            id
            amountInCents
            name
            originalName
            description
            tpId
            accountId
            appliedRules {
              id
              nameCriteria
            }
          }
        }
      }
    }
    GRAPHQL

    let(:response) do
      query(query_string, variables: { id: automation.id }, context: ctx)
    end
    it 'should return the expected response' do
      # expect(response.data['adminAutomation']).to(
      #   eq(
      #     {
      #       'id' => automation.id.to_s,
      #       'amountInCents' => 1000_00,
      #       'dayOne' => 1,
      #       'dayTwo' => 15,
      #       'frequency' => 'monthly',
      #       'name' => 'lol',
      #       'startsOn' => automation.starts_on.iso8601,
      #       'accountId' => account.id.to_s,
      #       'creatorId' => account.users.first.id.to_s,
      #       'ownerId' => nil,
      #       'recurringItemStreamId' => nil,
      #       'derivedScheduleDates' =>
      #         automation.derived_schedule_dates.map(&:iso8601),
      #       'automationRules' => [
      #         {
      #           'disbursements' => [
      #             {
      #               'amountInCents' => 10_000,
      #               'toId' => account.id.to_s,
      #               'toType' => 'Account',
      #               'transferContext' => 'transfer',
      #               'zetaPayeeId' => nil
      #             }
      #           ],
      #           'id' => automation_rule.id.to_s,
      #           'paycheckCycle' => 'a'
      #         }
      #       ],
      #       'automationInstances' => [
      #         {
      #           'amountInCents' => 10_000,
      #           'id' => automation_instance.id.to_s,
      #           'results' => []
      #         }
      #       ],
      #       'active' => true,
      #       'automationType' => 'Paycheck',
      #       'ownerName' => nil,
      #       'scheduleEditable' => true
      #     }
      #   )
      # )
    end
  end
end
