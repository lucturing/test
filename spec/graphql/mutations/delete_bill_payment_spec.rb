require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::DeleteBillPayment do
  let(:account) { create(:account) }
  let!(:user) { account.users.first }
  let!(:bcp) { create(:bill_counterparty, creator: user, account: account) }
  let(:bp) do
    create(
      :bill_payment,
      bill_counterparty: bcp,
      account: account,
      creator: user,
      tp_status: 'pending'
    )
  end

  let(:ctx) { { current_user: user } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

  context 'user is not signed in' do
    let(:ctx) { { current_user: nil } }

    it 'returns an error response' do
      expect(subject.resolve(id: bp.id)).to eq OpenStruct.new(
           bill_payment: nil,
           errors: [{ path: %w[attributes user], message: 'must be signed in' }]
         )
    end
  end

  context 'with valid arguments' do
    it 'marks the bill payment as canceled' do
      expect(bp.canceled?).to eq false
      resp = subject.resolve(id: bp.id)
      expect(resp.errors).to eq []
      expect(resp.bill_payment.canceled?).to eq true
    end
  end

  describe 'integration' do
    let(:query_string) do
      <<-GRAPHQL
        mutation deleteBillPayment($input: DeleteBillPaymentInput!) {
          deleteBillPayment(input: $input) {
            billPayment {
              id
              canceledAt
            }
            errors {
              path
              message
            }
          }
        }
      GRAPHQL
    end

    context 'transaction type' do
      let(:response) do
        mutation(
          query_string,
          variables: { input: { id: bp.id } }, context: { current_user: user }
        )
      end

      it 'should return the expected response' do
        expect(response.data['errors']).to eq nil
        expect(response.data['deleteBillPayment']['billPayment']['id']).to eq bp
             .id.to_s
        expect(
          response.data['deleteBillPayment']['billPayment']['canceledAt']
        ).to_not eq nil
      end
    end
  end
end
