require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::Transfers do
  let(:account) { create(:account) }
  let(:user) { account.users.first }
  let(:cp) { create(:counterparty, creator_id: user.id) }
  let(:goal) do
    create(:goal, account: account, user_ids: account.user_ids, creator: user)
  end
  let(:bill) { create(:bill, frequency: 'monthly') }
  let!(:xfer) do
    create(
      :transfer,
      from: cp,
      to: account,
      creator: user,
      amount_in_cents: 10_000,
      source: bill.bill_payments.first
    )
  end
  let!(:book_xfer) do
    create(
      :transfer,
      from: account,
      to: goal,
      creator: user,
      amount_in_cents: 5_000
    )
  end
  let(:paycheck) { create(:paycheck, creator: user) }
  let(:automation_disbursements) do
    [
      {
        'amount_in_cents' => 10_00,
        'to_id' => cp.id,
        'to_type' => 'Counterparty'
      },
      { 'amount_in_cents' => 5_00, 'to_id' => goal.id, 'to_type' => 'Goal' }
    ]
  end
  let!(:payday_instance) do
    create(
      :payday_instance,
      process_on: Date.current,
      status: 'pending',
      paycheck_rule:
        create(
          :paycheck_rule,
          paycheck: paycheck,
          disbursements: automation_disbursements
        ),
      paycheck: paycheck
    )
  end

  let(:expected_payday_rollup) { PaydayAutomationTransfer.new(payday_instance) }

  let(:context) { { current_user: user } }
  let(:subject) do
    described_class.new(object: nil, context: context, field: nil)
  end

  describe '#resolve' do
    context 'without an authenticated user' do
      it 'returns an empty response' do
        expect(
          described_class.new(object: nil, context: {}, field: nil).resolve
        ).to eq Transfer.none
      end
    end

    context 'with an authenticated user' do
      it 'returns all returns transfers the user can see for include_all' do
        expect(
          subject.resolve(account_id: account.id, include_all: true)
        ).to contain_exactly(xfer, book_xfer, expected_payday_rollup)
      end
    end
  end

  describe 'integration' do
    let(:query_string) { <<-GRAPHQL }
        query transfers($includeAll: Boolean) {
          transfers(includeAll: $includeAll) {
            id
            creator {
              ... on User {
                id
              }
            }
            from {
              ... on Account {
                id
              }
              ... on Goal {
                id
              }
              ... on Counterparty {
                id
              }
            }
            to {
              ... on Account {
                id
              }
              ... on Goal {
                id
              }
              ... on Counterparty {
                id
              }
            }
            frequency
            amountInCents
            eligibleForRetry
            billPayment {
              id
            }
          }
        }
      GRAPHQL

    let(:response) do
      query(query_string, variables: { include_all: true }, context: context)
    end

    it 'should return the expected response' do
      expect(response.data['transfers']).to(
        match_array(
          [
            {
              'id' => xfer.id.to_s,
              'creator' => {
                'id' => xfer.creator_id.to_s
              },
              'from' => {
                'id' => xfer.from.id.to_s
              },
              'to' => {
                'id' => xfer.to.id.to_s
              },
              'frequency' => 'monthly',
              'amountInCents' => xfer.amount_in_cents,
              'eligibleForRetry' => false,
              'billPayment' => {
                'id' => xfer.source_id.to_s
              }
            },
            {
              'id' => book_xfer.id.to_s,
              'creator' => {
                'id' => xfer.creator_id.to_s
              },
              'from' => {
                'id' => book_xfer.from.id.to_s
              },
              'to' => {
                'id' => book_xfer.to.id.to_s
              },
              'frequency' => 'onetime',
              'amountInCents' => book_xfer.amount_in_cents,
              'eligibleForRetry' => false,
              'billPayment' => nil
            },
            {
              'id' => payday_instance.id.to_s,
              'creator' => {
                'id' => paycheck.creator.id.to_s
              },
              'from' => {
                'id' => paycheck.account.id.to_s
              },
              'to' => {
                'id' => paycheck.account.id.to_s
              },
              'frequency' => 'semi_monthly',
              'amountInCents' => 1500,
              'eligibleForRetry' => false,
              'billPayment' => nil
            }
          ]
        )
      )
    end
  end
end
