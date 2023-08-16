require 'rails_helper'

RSpec.describe AutomationInstanceTransfer do
  include GraphQL::TestHelpers
  let!(:user) { create :user, :with_partner, :with_account }
  let(:account) { user.accounts.first }
  let(:cp) { create(:counterparty, creator_id: user.id) }
  let(:goal) do
    create(:goal, account: account, user_ids: account.user_ids, creator: user)
  end
  let(:automation) do
    create :automation, creator: user, frequency: 'monthly', account: account
  end

  let(:automation_rule) do
    create(:automation_rule, automation: automation).tap do |pr|
      pr.automation_disbursements.create(target: cp, amount_in_cents: 10_00)
      pr.automation_disbursements.create(target: goal, amount_in_cents: 5_00)
    end
  end

  let!(:automation_instance) do
    automation_rule.automation_instances.destroy_all
    create(
      :automation_instance,
      process_on: Date.current,
      status: 'pending',
      automation_rule: automation_rule,
      automation: automation
    )
  end

  subject { described_class.new(automation) }

  describe '#serialization' do
    let(:query_string) { <<-GRAPHQL }
        query transfers {
          paginatedTransfers(
            objId: #{account.id},
            objType: "#{account.class.name}",
            filter: scheduled
          ) {
            id
            amountInCents
            billPayment { id }
            cancelationCode
            canceledAt
            canceledByUser
            completionEstimate
            createdAt
            creator {
              ... on User {
                id
              }
            }
            creatorId
            direction
            disbursements {
              id
              effects {
                amountInCents
                to { 
                  ... on Account { id }
                  ... on Counterparty { id }
                  ... on Goal { id }
                  ... on BillReserve { id }
                }
                toType
                toId
              }
            }
            editable
            eligibleForRetry
            error
            errorCta
            errorLocation
            expectedHoldDays
            frequency
            from { 
              ... on Account { id }
              ... on Counterparty { id }
              ... on Goal { id }
              ... on BillReserve { id }
            }
            fromType
            includeFullAvailableAccountBalance
            limitType
            memo
            notes
            objectType
            owner { id }
            ownerAvatarUrl
            processAt
            processOn
            processedAt
            provider
            recurringTransfer {
              id
            }
            retryableByUser
            service
            source {
              ... on AutomationInstance { 
                id
                paycheckName 
              }
            }
            sourceType
            status
            to { 
              ... on Account { id }
              ... on Counterparty { id }
              ... on Goal { id }
              ... on BillReserve { id }
            }
            toType
            tpError
            tpId
            transactions {
              id
            }
            zetaContext
          }
        }
      GRAPHQL

    let(:response) do
      query(query_string, variables: {}, context: { current_user: user })
    end

    it 'should return the expected response' do
      puts response.errors unless response.errors.blank?
      expect(response.data['paginatedTransfers'].first).to(
        match(
          {
            'amountInCents' => 1500,
            'billPayment' => nil,
            'cancelationCode' => nil,
            'canceledAt' => nil,
            'canceledByUser' => false,
            'completionEstimate' => Date.current.iso8601,
            'createdAt' => automation_instance.reload.created_at.iso8601,
            'creator' => {
              'id' => user.id.to_s
            },
            'creatorId' => user.id.to_s,
            'direction' => 'debit',
            'disbursements' => [
              {
                'id' => a_kind_of(String),
                'effects' => [
                  {
                    'amountInCents' => 1000,
                    'to' => {
                      'id' => cp.id.to_s
                    },
                    'toId' => cp.id.to_s,
                    'toType' => 'Counterparty'
                  },
                  {
                    'amountInCents' => 500,
                    'to' => {
                      'id' => goal.id.to_s
                    },
                    'toId' => goal.id.to_s,
                    'toType' => 'Goal'
                  }
                ]
              }
            ],
            'editable' => false,
            'eligibleForRetry' => false,
            'error' => nil,
            'errorCta' => nil,
            'errorLocation' => nil,
            'expectedHoldDays' => nil,
            'frequency' => 'monthly',
            'from' => {
              'id' => account.id.to_s
            },
            'fromType' => 'Account',
            'id' => "automation_instance_#{automation_instance.id}",
            'includeFullAvailableAccountBalance' => true,
            'limitType' => 'automation_ach_credit',
            'memo' => nil,
            'notes' => automation.name,
            'objectType' => 'Transfer',
            'owner' => {
              'id' => user.id.to_s
            },
            'ownerAvatarUrl' => nil,
            'processAt' => Date.current.iso8601,
            'processOn' => Date.current.iso8601,
            'processedAt' => nil,
            'provider' => nil,
            'recurringTransfer' => nil,
            'retryableByUser' => false,
            'service' => 'sameday_transfers',
            'source' => {
              'id' => automation_instance.id.to_s,
              'paycheckName' => automation.name
            },
            'sourceType' => 'AutomationInstance',
            'status' => 'pending',
            'to' => {
              'id' => account.id.to_s
            },
            'toType' => 'Account',
            'tpError' => nil,
            'tpId' => nil,
            'transactions' => [],
            'zetaContext' => 'automation'
          }
        )
      )
    end
  end
end
