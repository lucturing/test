require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::Admin::BillPayments do
  let(:admin) { create(:admin) }
  let(:account) { create(:account) }
  let(:user) { account.users.first }

  let(:context) { { current_admin: admin } }
  let(:subject) do
    described_class.new(object: nil, context: context, field: nil)
  end

  let!(:payment) do
    create(
      :bill_payment,
      account: account,
      creator: user,
      due_date: 2.days.from_now
    )
  end

  describe '#resolve' do
    context 'without an authenticated admin' do
      it 'returns an empty response' do
        r =
          described_class
            .new(object: nil, context: {}, field: nil)
            .resolve(account_id: account.id)
        expect(r.payments).to eq ::BillPayment.none
        expect(r.page_count).to eq 1
      end
    end

    context 'with an authenticated admin' do
      it 'raises an error with no args' do
        expect { subject.resolve }.to raise_error ArgumentError
      end

      it 'returns the payments for the account with valid arguments' do
        r = subject.resolve(account_id: account.id)
        expect(r.payments.to_a).to eq [payment]
        expect(r.page_count).to eq 1
      end
    end
  end

  describe 'integration' do
    let(:query_string) { <<-GRAPHQL }
      query adminBillPayments($accountId: ID!) {
        adminBillPayments(accountId: $accountId) {
          payments {
            id
            amountInCents
            billId
          }
        }
      }
      GRAPHQL

    context 'payments' do
      let(:response) do
        query(
          query_string,
          variables: {
            account_id: account.id
          },
          context: context
        )
      end

      it 'should return the expected response' do
        expect(response.data['adminBillPayments']['payments']).to eq(
          [
            {
              'id' => payment.id.to_s,
              'amountInCents' => payment.amount_in_cents,
              'billId' => nil
            }
          ]
        )
      end
    end
  end
end
