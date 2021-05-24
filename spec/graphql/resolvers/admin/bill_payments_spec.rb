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

  let(:bcp) do
    create(
      :bill_counterparty,
      account: account,
      creator: user,
      payment_method: 'check',
      street_address_1: '10 Something St',
      tp_id: 'bcp_123'
    )
  end

  let!(:payment) do
    create(
      :bill_payment,
      bill_id: nil,
      send_date: 2.days.from_now,
      account: account,
      from: account,
      creator: user,
      due_date: 6.days.from_now,
      bill_counterparty: bcp
    )
  end

  describe '#resolve' do
    context 'without an authenticated admin' do
      it 'returns an empty response' do
        r =
          described_class.new(object: nil, context: {}, field: nil).resolve(
            account_id: account.id
          )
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
    let(:query_string) do
      <<-GRAPHQL
      query adminBillPayments($accountId: ID!) {
        adminBillPayments(accountId: $accountId) {
          payments {
            id
            amountInCents
            billId
            billCounterparty {
              id
              name
              tpId
              paymentMethod
              streetAddress1
            }
          }
        }
      }
      GRAPHQL
    end

    context 'payments' do
      let(:response) do
        query(
          query_string,
          variables: { account_id: account.id }, context: context
        )
      end

      it 'should return the expected response' do
        expect(response.data['adminBillPayments']['payments']).to eq(
          [
            {
              'id' => payment.id.to_s,
              'amountInCents' => payment.amount_in_cents,
              'billId' => nil,
              'billCounterparty' => {
                'id' => payment.bill_counterparty.id.to_s,
                'name' => payment.bill_counterparty.name,
                'paymentMethod' => payment.bill_counterparty.payment_method,
                'streetAddress1' => payment.bill_counterparty.street_address_1,
                'tpId' => payment.bill_counterparty.tp_id.to_s
              }
            }
          ]
        )
      end
    end
  end
end
