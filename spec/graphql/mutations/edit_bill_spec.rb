require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::EditBill do
  let(:account) { create(:account) }
  let!(:user) { account.users.first }
  let!(:bcp) do
    create(:bill_counterparty, creator: user, account: account, tp_id: nil)
  end
  let(:bill) do
    create(
      :bill,
      bill_counterparty: bcp,
      account: account,
      creator: user,
      starts_on: Date.today,
      amount_in_cents: 10_000
    )
  end

  let(:ctx) { { current_user: user } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

  context 'user is not signed in' do
    let(:ctx) { { current_user: nil } }

    it 'returns an error response' do
      expect(subject.resolve(id: bill.id)).to eq OpenStruct.new(
           bill: nil,
           errors: [{ path: %w[attributes user], message: 'must be signed in' }]
         )
    end
  end

  context 'when updating the amount' do
    it 'updates the amount and reissues the payments' do
      orig_pmt = bill.bill_payments.not_canceled.first
      expect(orig_pmt.amount_in_cents).to eq 10_000
      expect(bill.bill_payments.pluck(:id)).to eq [orig_pmt.id]
      resp = subject.resolve(id: bill.id, amount_in_cents: 12_345)
      expect(resp.errors).to eq []
      expect(resp.bill.amount_in_cents).to eq 12_345
      expect(
        resp.bill.bill_payments.not_canceled.first.amount_in_cents
      ).to eq 12_345
      expect(resp.bill.bill_payments.not_canceled.pluck(:id)).to_not eq [
                                                                          orig_pmt
                                                                            .id
                                                                        ]
    end
  end

  describe 'integration' do
    let(:query_string) do
      <<-GRAPHQL
        mutation editBill($input: EditBillInput!) {
          editBill(input: $input) {
            bill {
              id
              amountInCents
            }
            errors {
              path
              message
            }
          }
        }
      GRAPHQL
    end

    context 'bill type' do
      let(:response) do
        mutation(
          query_string,
          variables: { input: { id: bill.id, amount_in_cents: 54_321 } },
          context: { current_user: user }
        )
      end

      it 'should return the expected response' do
        expect(response.data['errors']).to eq nil
        expect(response.data['editBill']['bill']['id']).to eq bill.id.to_s
        expect(response.data['editBill']['bill']['amountInCents']).to eq 54_321
      end
    end
  end
end
