require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::BillsByDueDate, :include_vault_client do
  let(:account) { create(:account) }
  let(:user) { account.users.first }
  let(:yesterday) { today - 1.day }
  let(:today) { Date.new(2024, 1, 31) }

  let!(:paycheck_stream) do
    Timecop.freeze(yesterday) do
      create(
        :paycheck_stream,
        account:,
        frequency: 'monthly',
        day_one: today.day,
        first_occurrence_at: today - 1.month,
        last_occurrence_at: today - 1.month
      )
    end
  end

  let!(:automation) do
    Timecop.freeze(yesterday - 1.day) do
      create(
        :automation,
        account:,
        activated_at: yesterday,
        frequency: 'monthly',
        day_one: today.day,
        starts_on: yesterday
      )
    end
  end

  let!(:bill) do
    Timecop.freeze(yesterday) do
      create(
        :bill,
        creator: user,
        account:,
        day_one: today.day,
        frequency: 'monthly',
        starts_on: yesterday
      )
    end
  end

  let(:bp) { bill.bill_payments.find_by(due_date: today) }

  let!(:flex_bill) do
    Timecop.freeze(yesterday) do
      create(
        :bill,
        :autopay,
        reserve_mode: 'manual',
        creator: user,
        account:,
        day_one: today.day,
        frequency: 'monthly',
        starts_on: yesterday
      )
    end
  end
  let(:flex_bp) { flex_bill.bill_payments.find_by(due_date: today) }

  let(:ctx) { { current_user: user } }
  subject { described_class.new(object: nil, context: ctx, field: nil) }

  before { Timecop.freeze(today) }
  after { Timecop.return }

  describe '#resolve' do
    context 'without a signed-in user' do
      let(:ctx) { {} }

      it 'returns nothing' do
        expect(
          subject.resolve(account_id: account.id, due_date: today)
        ).to be nil
      end
    end

    context 'user signed in' do
      it 'returns bills due on this date' do
        expect(
          subject.resolve(account_id: account.id, due_date: today)
        ).to contain_exactly(
          an_object_having_attributes(bill:, bill_payment: bp),
          an_object_having_attributes(bill: flex_bill, bill_payment: flex_bp)
        )
      end

      it 'returns bills due on a future date', :aggregate_failures do
        result = subject.resolve(
          account_id: account.id,
          due_date: today + 1.month
        )

        expect(result.map do |r|
                 [r.bill.id, r.bill_payment.id]
               end).to contain_exactly(
                 [bill.id,
                  nil],
                 [flex_bill.id,
                  flex_bill.bill_payments.find_by(due_date: today + 1.month).id]
               )
      end

      context 'no bills due on this date' do
        it 'returns an empty collection' do
          expect(
            subject.resolve(account_id: account.id, due_date: today + 1.day)
          ).to eq([])
        end
      end
    end
  end

  describe 'integration' do
    let(:query_string) { <<-GRAPHQL }
      query billsByDueDate($accountId: ID!, $dueDate: ISO8601Date!, $includePaychecks: Boolean) {
        billsByDueDate(accountId: $accountId, dueDate: $dueDate, includePaychecks: $includePaychecks) {
          bill {
            id
            emoji
            name
            autopay
            reserveMode
          }
          billPayment {
            id
            dueDate
            amountInCents
            reservedInCents
            underfunded
            status
          }
          item {
            amountInCents
            autopay
            category
            dueDate
            emoji
            id
            itemType
            name
            reservedInCents
            reserveMode
            status
            underfunded
            frequency
            owner
          }
        }
      }
    GRAPHQL

    let(:response) do
      query(
        query_string,
        variables: {
          page: 2,
          per_page: 2,
          account_id: account.id,
          due_date: today.iso8601
        },
        context: ctx
      )
    end

    # Delete one BP so we can test serialization of scheduled-only
    before { bp.destroy! }
    it 'returns expected data in the right format' do
      items = response.data['billsByDueDate'].sort_by do |item|
        item['bill']['id']
      end
      expected = [
        {
          'bill' => {
            'autopay' => false,
            'emoji' => bill.emoji,
            'id' => bill.id.to_s,
            'name' => bill.name,
            'reserveMode' => 'smart'
          },
          'billPayment' => {
            'amountInCents' => bill.amount_in_cents,
            'dueDate' => today.iso8601,
            'id' => nil,
            'reservedInCents' => 0,
            'status' => 'not_yet_created',
            'underfunded' => false
          },
          'item' => {
            'amountInCents' => bill.amount_in_cents,
            'autopay' => false,
            'category' => bill.category,
            'dueDate' => today.iso8601,
            'emoji' => bill.emoji,
            'id' => bill.id.to_s,
            'itemType' => 'Bill',
            'name' => bill.name,
            'reservedInCents' => 0,
            'reserveMode' => 'smart',
            'status' => 'not_yet_created',
            'underfunded' => false,
            'frequency' => bill.frequency,
            'owner' => user.name
          }
        },
        {
          'bill' => {
            'autopay' => true,
            'emoji' => flex_bill.emoji,
            'id' => flex_bill.id.to_s,
            'name' => flex_bill.name,
            'reserveMode' => 'manual'
          },
          'billPayment' => {
            'amountInCents' => flex_bp.amount_in_cents,
            'dueDate' => today.iso8601,
            'id' => flex_bp.id.to_s,
            'reservedInCents' => 0,
            'status' => flex_bp.status,
            'underfunded' => true
          },
          'item' => {
            'amountInCents' => flex_bill.amount_in_cents,
            'autopay' => true,
            'category' => flex_bill.category,
            'dueDate' => today.iso8601,
            'emoji' => flex_bill.emoji,
            'id' => flex_bill.id.to_s,
            'itemType' => 'Bill',
            'name' => flex_bill.name,
            'reservedInCents' => 0,
            'reserveMode' => 'manual',
            'status' => flex_bp.status,
            'underfunded' => true,
            'frequency' => flex_bill.frequency,
            'owner' => user.name
          }
        }
      ].sort_by { |item| item['bill']['id'] }
      expect(items).to eq(expected)
    end

    context 'with automations and paycheck streams' do
      before do
        [bill, flex_bill].each do |b|
          b.update(deleted_at: Time.current, deleter: user)
          b.cancel_upcoming_payments(user:)
        end
      end
      let(:response) do
        query(
          query_string,
          variables: {
            include_paychecks: true,
            account_id: account.id,
            due_date: today.iso8601
          },
          context: ctx
        )
      end

      it 'returns expected data in the right format' do
        expect(response.data['billsByDueDate']).to eq(
          [
            {
              'bill' => nil,
              'billPayment' => nil,
              'item' => {
                'amountInCents' => paycheck_stream.latest_amount_in_cents,
                'autopay' => false,
                'category' => 'paycheck',
                'dueDate' => today.iso8601,
                'emoji' => '💰',
                'id' => paycheck_stream.id.to_s,
                'itemType' => 'PaycheckStream',
                'name' => paycheck_stream.company_name,
                'reservedInCents' => nil,
                'reserveMode' => nil,
                'status' => paycheck_stream.status_for(today),
                'underfunded' => false,
                'frequency' => paycheck_stream.frequency,
                'owner' => nil
              }
            },
            {
              'bill' => nil,
              'billPayment' => nil,
              'item' => {
                'amountInCents' => automation.amount_in_cents,
                'autopay' => false,
                'category' => nil,
                'dueDate' => today.iso8601,
                'emoji' => '💰',
                'id' => automation.id.to_s,
                'itemType' => 'Automation',
                'name' => automation.name,
                'reservedInCents' => nil,
                'reserveMode' => nil,
                'status' => automation.status_for(today),
                'underfunded' => false,
                'frequency' => automation.frequency,
                'owner' => user.name
              }
            }
          ]
        )
      end
    end
  end
end
