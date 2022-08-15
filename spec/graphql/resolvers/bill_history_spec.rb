require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::BillHistory do
  let(:account) { create(:account) }
  let!(:user) { account.users.first }
  let(:bill) { create :bill, creator: user, account: account }
  let(:ctx) { { current_user: user } }

  let!(:skipped_payment) do
    create :bill_payment, :skipped, due_date: 2.days.ago, bill: bill
  end
  let!(:paid_payment) do
    create :bill_payment,
           :paid,
           transaction_appeared_at: 4.days.ago,
           due_date: 4.days.ago,
           bill: bill
  end
  let(:paid_tx) { paid_payment.trans.first }

  describe 'integration' do
    let(:query_string) { <<-GRAPHQL }
        query billHistory($billId: ID!, $page: Int, $perPage: Int) {
          billHistory(billId: $billId, page: $page, perPage: $perPage) {
            page
            perPage
            items {
              id
              itemType
              name
              date
              status
              amountInCents
              category
              ownership
            }
          }
        }
      GRAPHQL

    context 'account type' do
      let(:response) do
        query(query_string, variables: { bill_id: bill.id }, context: ctx)
      end

      it 'should return the expected response' do
        expect(response.data['billHistory']).to eq(
          'page' => 1,
          'perPage' => 3,
          'items' => [
            {
              'id' => skipped_payment.id.to_s,
              'itemType' => 'bill_payment',
              'name' => bill.name,
              'date' => skipped_payment.due_date.iso8601,
              'status' => 'skipped',
              'amountInCents' => skipped_payment.amount_in_cents,
              'category' => nil,
              'ownership' => 'personal'
            },
            {
              'id' => paid_tx.id.to_s,
              'itemType' => 'transaction',
              'name' => paid_tx.name,
              'date' => paid_tx.bank_timestamp.to_date.iso8601,
              'status' => 'posted',
              'amountInCents' => paid_tx.amount_in_cents,
              'category' => paid_tx.category&.name,
              'ownership' => 'shared'
            }
          ]
        )
      end
    end
  end
end
