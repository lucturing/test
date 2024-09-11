require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::PaginatedBillPayments do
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
      starts_on: Date.current
    )
  end
  let!(:in_reserve_window) do
    create(
      :bill_payment,
      bill:,
      status: 'pending',
      due_date: Date.current,
      amount_in_cents: 100
    )
  end

  let!(:outside_reserve_window) do
    create(
      :bill_payment,
      bill:,
      status: 'pending',
      due_date: account.bill_reserve_window_end + 1.day,
      amount_in_cents: 100
    )
  end

  let(:context) { { current_user: user } }
  let(:subject) do
    described_class.new(object: nil, context:, field: nil)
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
      context 'when including reserve window payments' do
        it 'returns all bill payments' do
          expect(subject.resolve(
            bill_id: bill.id,
            include_reserve_list: true
          ).bill_payments).to contain_exactly(
            in_reserve_window, outside_reserve_window
          )
        end
      end

      context 'when excluding reserve window payments' do
        it 'returns only bill payments outside the reserve window' do
          expect(
            subject.resolve(
              bill_id: bill.id,
              include_reserve_list: false
            ).bill_payments
          ).to contain_exactly(outside_reserve_window)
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
          'total' => 1,
          'billPayments' => [
            {
              'id' => outside_reserve_window.id.to_s,
              'status' => outside_reserve_window.status,
              'dueDate' => outside_reserve_window.due_date.iso8601,
              'amountInCents' => outside_reserve_window.amount_in_cents
            }
          ]
        )
      end
    end
  end
end
