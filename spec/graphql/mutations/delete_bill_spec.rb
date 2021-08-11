require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::DeleteBill do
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
      starts_on: Date.current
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

  context 'with valid arguments' do
    it 'marks the bill deleted and cancels any bill payments' do
      expect(bill.bill_payments.where(canceled_at: nil).count).to eq 1
      expect(bill.deleted_at).to eq nil
      resp = subject.resolve(id: bill.id)
      expect(resp.errors).to eq []
      expect(resp.bill.deleted_at).to_not eq nil
      expect(resp.bill.deleter).to eq user
      expect(
        bill.reload.bill_payments.where.not(canceled_at: nil).count
      ).to eq 1
    end
  end

  describe 'integration' do
    let(:query_string) { <<-GRAPHQL }
        mutation deleteBill($input: DeleteBillInput!) {
          deleteBill(input: $input) {
            bill {
              id
              deletedAt
            }
            errors {
              path
              message
            }
          }
        }
      GRAPHQL

    context 'bill type' do
      let(:response) do
        mutation(
          query_string,
          variables: {
            input: {
              id: bill.id
            }
          },
          context: {
            current_user: user
          }
        )
      end

      it 'should return the expected response' do
        expect(response.data['errors']).to eq nil
        expect(response.data['deleteBill']['bill']['id']).to eq bill.id.to_s
        expect(response.data['deleteBill']['bill']['deletedAt']).to_not eq nil
      end
    end
  end
end
