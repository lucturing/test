require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::PaginatedBillPayments do
  let(:today) { Date.new(2024, 8, 20) }
  let(:account) { create(:account) }
  let(:user) { account.users.first }
  let(:bill) do
    create(
      :bill,
      :skip_payment_creation,
      creator: user,
      account:,
      day_one: 1,
      frequency: 'monthly',
      starts_on: today
    )
  end
  let!(:in_reserve_window) do
    create(
      :bill_payment,
      bill:,
      status: 'pending',
      due_date: today,
      amount_in_cents: 100
    )
  end

  let!(:outside_reserve_window) do
    Timecop.freeze(today) do
      create(
        :bill_payment,
        bill:,
        status: 'pending',
        due_date: today + account.bill_reserve_window_days.days + 1.day,
        amount_in_cents: 100
      )
    end
  end

  let!(:past_bp) do
    Timecop.freeze(today) do
      create(
        :bill_payment,
        bill:,
        status: 'completed',
        due_date: today + 2.days,
        amount_in_cents: 100
      )
    end
  end

  let!(:errored_bp) do
    Timecop.freeze(today) do
      create(
        :bill_payment,
        bill:,
        status: 'error',
        transfer: create(:transfer, account:),
        transaction_appeared_at: today - 1.day,
        due_date: today + 1.day,
        amount_in_cents: 100
      )
    end
  end

  let(:context) { { current_user: user } }
  let(:subject) do
    described_class.new(object: nil, context:, field: nil)
  end

  before do
    Timecop.freeze(today)
  end

  after do
    Timecop.return
  end

  describe '#resolve' do
    context 'without an authenticated user' do
      it 'returns an empty response' do
        expect(
          described_class.new(object: nil, context: {}, field: nil).resolve(
            bill_id: bill.id
          )
        ).to be nil
      end
    end

    context 'with an authenticated user' do
      context 'when not historical' do
        it 'returns all bill payments' do
          expect(subject.resolve(
            bill_id: bill.id,
            historical: false
          ).bill_payments).to contain_exactly(
            errored_bp,
            in_reserve_window,
            outside_reserve_window,
            past_bp
          )
        end
      end

      context 'when historical only' do
        it 'returns only past bill payments' do
          expect(
            subject.resolve(
              bill_id: bill.id,
              historical: true
            ).bill_payments
          ).to contain_exactly(past_bp, errored_bp)
        end
      end
    end
  end

  describe 'integration' do
    let(:query_string) { <<-GRAPHQL }
        query paginatedBillPayments($page: Int, $perPage: Int, $billId: ID!) {
          paginatedBillPayments(page: $page, perPage: $perPage, billId: $billId) {
            page
            perPage
            total
            billPayments {
              id
              status
              dueDate
              amountInCents
            }
          }
        }
    GRAPHQL

    context 'bills type' do
      let(:response) do
        query(
          query_string,
          variables: {
            bill_id: bill.id
          },
          context:
        )
      end

      it 'should return the expected response' do
        expect(response.data['paginatedBillPayments']).to match(
          'page' => 1,
          'perPage' => 20,
          'total' => 2,
          'billPayments' => [
            {
              'id' => past_bp.id.to_s,
              'status' => past_bp.status,
              'dueDate' => past_bp.due_date.iso8601,
              'amountInCents' => past_bp.amount_in_cents
            },
            {
              'id' => errored_bp.id.to_s,
              'status' => errored_bp.status,
              'dueDate' => errored_bp.due_date.iso8601,
              'amountInCents' => errored_bp.amount_in_cents
            }
          ]
        )
      end
    end
  end
end
