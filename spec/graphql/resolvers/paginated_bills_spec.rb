require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::PaginatedBills do
  let(:account) { create(:account) }
  let(:user) { account.users.first }
  let!(:bill) do
    create(
      :bill,
      creator: user,
      account: account,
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
      account: account,
      day_one: 1,
      frequency: 'monthly',
      starts_on: Date.current
    )
  end
  let(:context) { { current_user: user } }
  let(:subject) do
    described_class.new(object: nil, context: context, field: nil)
  end

  describe '#resolve' do
    context 'without an authenticated user' do
      it 'returns an empty response' do
        expect(
          described_class.new(object: nil, context: {}, field: nil).resolve
        ).to be nil
      end
    end

    context 'with an authenticated user' do
      it 'returns bill info for the users last active relationship' do
        expect(subject.resolve.bills.to_a).to eq [bill]
      end
    end

    context 'when filtering by reserve mode' do
      it 'defautls to smart reserve bills' do
        expect(subject.resolve.bills.to_a).to eq [bill]
      end

      it 'can return flex bills too' do
        expect(subject.resolve(reserve_mode: 'manual').bills.to_a).to eq [
             flex_bill
           ]
      end
    end
  end

  describe 'integration' do
    let(:query_string) { <<-GRAPHQL }
        query paginatedBills($page: Int, $perPage: Int, $accountIds: [ID!], $reserveMode: String) {
          paginatedBills(page: $page, perPage: $perPage, accountIds: $accountIds,reserveMode: $reserveMode) {
            page
            perPage
            total
            bills {
              id
              emoji
              nextUnpaidDueDate
              reserveTargetInCents
            }
          }
        }
      GRAPHQL

    context 'bills type' do
      let(:response) do
        query(
          query_string,
          variables: {
            account_ids: [account.id]
          },
          context: context
        )
      end

      it 'should return the expected response' do
        expect(response.data['paginatedBills']).to match(
          'page' => 1,
          'perPage' => 20,
          'total' => 1,
          'bills' => [
            {
              'id' => bill.id.to_s,
              'emoji' => bill.emoji,
              'reserveTargetInCents' => bill.amount_in_cents,
              'nextUnpaidDueDate' =>
                bill.next_outstanding_bill_payment.due_date.iso8601
            }
          ]
        )
      end
    end
  end
end
