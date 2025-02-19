require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::AutomationAutoSuggestions do
  let(:today) { Date.new(2025, 1, 28) }
  let_it_be(:account) { create(:account) }
  let(:user) { account.users.first }
  let!(:bill) do
    create(
      :bill,
      account:,
      creator: user,
      starts_on: Date.current,
      day_one: 1,
      day_two: 15,
      amount_in_cents: 100_00,
      frequency: 'weekly',
      reserve_mode: 'manual'
    )
  end
  let(:subaccount) { bill.bill_reserve }
  let!(:paycheck_stream) do
    create(
      :paycheck_stream,
      account:,
      latest_amount_in_cents: 2_000_00,
      frequency: 'semi_monthly',
      day_one: 1,
      day_two: 15
    )
  end
  let(:counterparty) { create(:counterparty, creator: user) }
  let(:other_counterparty) do
    create(:counterparty, creator: user, name: 'D')
  end
  let(:recurring_xfer) do
    create(
      :recurring_transfer,
      account:,
      amount_in_cents: 250_00,
      day_one: 3,
      frequency: 'weekly',
      to: account,
      from: counterparty
    )
  end

  let!(:existing) do
    result = create(
      :automation,
      :with_rules,
      account:,
      type: 'RecurringDeposit',
      amount_in_cents: 250_00,
      frequency: 'weekly',
      day_one: 3,
      day_two: nil,
      source: recurring_xfer,
      disbursement_strategy: 'user_defined',
      name: 'Boop Toot',
      activated_at: today - 1.month,
      disbursements: [
        {
          target: bill.bill_reserve,
          amount_in_cents: 5_00
        },
        {
          target: other_counterparty,
          amount_in_cents: 30_00
        }
      ]
    )
    Automation.find(result.id) # factory is not returning the correct type?
  end
  let(:ctx) { { current_user: user } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

  before do
    Timecop.freeze(today)
  end
  after do
    Timecop.return
  end

  before { allow(SecureRandom).to receive(:hex).and_return('1234') }

  describe '#resolve' do
    context 'without an authenticated user' do
      let(:ctx) { { current_user: nil } }
      it 'returns an empty response' do
        expect(
          subject.resolve(subaccount_ids: [subaccount.id])
        ).to eq []
      end
    end

    context 'with an authenticated user' do
      it 'returns the suggested disbursements', :aggregate_failures do
        results = subject.resolve(subaccount_ids: [subaccount.id])
        expect(results.first).to have_attributes(
          account_id: account.id,
          active: true,
          amount_in_cents: 2_000_00,
          automation_id_to_replace: nil,
          automation_type: 'Paycheck',
          day_one: 1,
          day_two: 15,
          disbursement_strategy: 'lunchlady',
          fallback_to_ats: false,
          frequency: 'semi_monthly',
          name: paycheck_stream.company_name,
          owner_id: nil,
          source_id: paycheck_stream.id,
          source_type: 'PaycheckStream',
          starts_on: Date.current
        )
        expect(results.first.disbursement_suggestions.count).to eq 1
        expect(results.first.disbursement_suggestions.first).to have_attributes(
          to: bill.bill_reserve,
          amount_in_cents: 205_86.5,
          total_needed_in_cents: 216_70,
          automation_instance_count: 0.5,
          paycheck_instance_count: 0.5,
          other_contribution_amount_in_cents: 10_83.5,
          total_other_contribution_over_time: 5_41.75
        )

        expect(results.second).to have_attributes(
          account_id: account.id,
          active: true,
          amount_in_cents: 25_000,
          automation_id_to_replace: existing.id,
          automation_type: 'RecurringDeposit',
          day_one: 3,
          disbursement_strategy: 'user_defined',
          fallback_to_ats: false,
          frequency: 'weekly',
          name: 'Boop Toot',
          owner_id: nil,
          source_id: recurring_xfer.id,
          source_type: 'RecurringTransfer',
          starts_on: Date.current
        )
        expect(results.second.disbursement_suggestions.count).to eq 2
        expect(results.second.disbursement_suggestions.first).to have_attributes(
          to: bill.bill_reserve,
          amount_in_cents: 5_00,
          total_needed_in_cents: 100_00,
          automation_instance_count: 1,
          paycheck_instance_count: 1,
          other_contribution_amount_in_cents: 0,
          total_other_contribution_over_time: 0
        )
        expect(results.second.disbursement_suggestions.second).to have_attributes(
          to: other_counterparty,
          amount_in_cents: 30_00
        )
      end
    end
  end

  describe 'integration' do
    let(:query_string) { <<-GRAPHQL }
      query automationAutoSuggestions($subaccountIds: [ID!]!) {
        automationAutoSuggestions(subaccountIds: $subaccountIds) {
          accountId
          active
          amountInCents
          automationIdToReplace
          automationType
          dayOne
          dayTwo
          disbursementStrategy
          disbursementSuggestions {
            amountInCents
            toId
            toType
          }
          fallbackToAts
          name
          ownerId
          ownerName
          sourceId
          sourceType
          startsOn
        }
      }
    GRAPHQL

    let(:response) do
      query(
        query_string,
        variables: {
          subaccountIds: [subaccount.id]
        },
        context: ctx
      )
    end
    it 'should return the expected response' do
      puts response.errors unless response.errors.blank?

      expect(response.data['automationAutoSuggestions']).to eq(
        [
          {
            'accountId' => account.id.to_s,
            'active' => true,
            'amountInCents' => 200_000,
            'automationIdToReplace' => nil,
            'automationType' => 'Paycheck',
            'dayOne' => 1,
            'dayTwo' => 15,
            'disbursementStrategy' => 'lunchlady',
            'disbursementSuggestions' => [
              {
                'amountInCents' => 20_586, 'toId' => bill.id.to_s, 'toType' => 'BillReserve'
              }
            ],
            'fallbackToAts' => false,
            'name' => paycheck_stream.company_name,
            'ownerId' => nil,
            'ownerName' => nil,
            'sourceId' => paycheck_stream.id.to_s,
            'sourceType' => 'PaycheckStream',
            'startsOn' => today.strftime('%Y-%m-%d')
          },
          {
            'accountId' => account.id.to_s,
            'active' => true,
            'amountInCents' => 25_000,
            'automationIdToReplace' => existing.id.to_s,
            'automationType' => 'RecurringDeposit',
            'dayOne' => 3,
            'dayTwo' => nil,
            'disbursementStrategy' => 'user_defined',
            'disbursementSuggestions' => [
              {
                'amountInCents' => 500, 'toId' => bill.id.to_s, 'toType' => 'BillReserve'
              },
              {
                'amountInCents' => 3000, 'toId' => other_counterparty.id.to_s, 'toType' => 'Counterparty'
              }
            ],
            'fallbackToAts' => false,
            'name' => 'Boop Toot',
            'ownerId' => nil,
            'ownerName' => nil,
            'sourceId' => recurring_xfer.id.to_s,
            'sourceType' => 'RecurringTransfer',
            'startsOn' => today.strftime('%Y-%m-%d')
          }
        ]
      )
    end
  end
end
