require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::Bills do
  let(:account) { create(:account, bill_reserve_window_days: 31) }
  let(:user) { account.users.first }
  let!(:bill) do
    create(
      :bill,
      creator: user,
      account:,
      reserve_mode: :smart,
      day_one: 1,
      frequency: 'monthly',
      starts_on: Date.current
    )
  end

  let!(:flex_bill) do
    create(
      :bill,
      reserve_mode: :manual,
      creator: user,
      account:,
      day_one: 1,
      frequency: 'monthly',
      starts_on: Date.current
    )
  end
  let!(:automation) do
    create(
      :automation,
      amount_in_cents: 200
    ).tap do |a|
      create(
        :automation_rule,
        automation: a
      ).tap do |rule|
        create(
          :automation_disbursement,
          source: rule,
          amount_in_cents: 100,
          target: flex_bill.bill_reserve
        )
      end
    end
  end
  let(:context) { { current_user: user } }
  let(:subject) do
    described_class.new(object: nil, context:, field: nil)
  end

  describe '#resolve' do
    context 'without an authenticated user' do
      it 'returns an empty response' do
        expect(
          described_class.new(object: nil, context: {}, field: nil).resolve
        ).to eq Bill.none
      end
    end

    context 'with an authenticated user' do
      it 'returns bill info for the users last active relationship' do
        expect(subject.resolve.to_a).to eq [bill]
      end
    end

    context 'when filtering by reserve mode' do
      it 'defaults to smart reserve bills' do
        expect(subject.resolve.to_a).to eq [bill]
      end

      it 'can return flex bills too' do
        expect(subject.resolve(reserve_mode: 'manual').to_a).to eq [flex_bill]
      end
    end
  end

  describe 'integration' do
    let(:query_string) { <<-GRAPHQL }
        query bills($reserveMode: String, $transactionId: ID) {
          bills(reserveMode: $reserveMode) {
            id
            emoji
            nextUnpaidDueDate
            reserveTargetInCents
            incomingContributions {
              id
              contributionType
              amountInCents
              nextInstance {
                id
                type
              }
            }
            billReserve {
              id
              nickname
              emoji
              balanceInCents
              incomingAutomations {
                id
              }
            }
            associatableBillPayments(transactionId: $transactionId) {
              id
            }
            billPaymentsForReserveList {
              id
              dueDate
              status
              amountInCents
              reservedInCents
              editable
              underfundedBreadline
            }
            underfundedBreadline
            catchUpAmountInCents
          }
        }
    GRAPHQL

    context 'smart bills' do
      let(:response) { query(query_string, variables: {}, context:) }

      it 'should return the expected response' do
        puts response.inspect unless response.errors.blank?

        expect(response.data['bills'][0]).to eq(
          {
            'id' => bill.id.to_s,
            'emoji' => bill.emoji,
            'reserveTargetInCents' => bill.amount_in_cents,
            'billReserve' => nil,
            'nextUnpaidDueDate' =>
              bill.next_outstanding_bill_payment.due_date.iso8601,
            'associatableBillPayments' => [
              { 'id' => bill.associatable_bill_payments.first.id.to_s }
            ],
            'incomingContributions' => [],
            'billPaymentsForReserveList' => [
              {
                'id' => bill.bill_payments.first.id.to_s,
                'dueDate' => bill.bill_payments.first.due_date.iso8601,
                'status' => 'pending',
                'amountInCents' => bill.amount_in_cents,
                'reservedInCents' => 0,
                'editable' => true,
                'underfundedBreadline' => false
              }
            ],
            'underfundedBreadline' => nil,
            'catchUpAmountInCents' => nil
          }
        )
      end
    end

    context 'flex bills' do
      let(:response) do
        query(
          query_string,
          variables: {
            reserve_mode: ::Bill.reserve_modes[:manual]
          },
          context:
        )
      end

      it 'should return the expected response' do
        expect(response.data['bills'][0]).to eq(
          {
            'id' => flex_bill.id.to_s,
            'emoji' => flex_bill.emoji,
            'reserveTargetInCents' => flex_bill.amount_in_cents,
            'billReserve' => {
              'id' => flex_bill.bill_reserve.id.to_s,
              'nickname' => flex_bill.name,
              'emoji' => flex_bill.emoji,
              'balanceInCents' => 0,
              'incomingAutomations' => [
                { 'id' => automation.id.to_s }
              ]
            },
            'incomingContributions' => [{
              'id' => automation.id.to_s,
              'contributionType' => 'Automation',
              'amountInCents' => 100,
              'nextInstance' => {
                'id' => automation.next_unprocessed_instance.id.to_s,
                'type' => 'AutomationInstance'
              }
            }],
            'nextUnpaidDueDate' =>
              flex_bill.next_outstanding_bill_payment.due_date.iso8601,
            'associatableBillPayments' => [
              { 'id' => flex_bill.associatable_bill_payments.first.id.to_s }
            ],
            'billPaymentsForReserveList' => [
              {
                'id' => flex_bill.bill_payments.first.id.to_s,
                'dueDate' => flex_bill.bill_payments.first.due_date.iso8601,
                'status' => 'pending',
                'amountInCents' => flex_bill.amount_in_cents,
                'reservedInCents' => 0,
                'editable' => true,
                'underfundedBreadline' => false
              }
            ],
            'underfundedBreadline' => false,
            'catchUpAmountInCents' => 100
          }
        )
      end
    end
  end
end
