require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::RemediateBillPayment do
  let(:account) { create(:account) }
  let!(:user) { account.users.first }
  let!(:bcp) do
    create(
      :bill_counterparty,
      creator: user,
      account: account,
      merchant_code: 'bcp_123',
      tp_id: 'bcp_123',
      payment_method: 'ach'
    )
  end
  let(:bp) do
    create(
      :bill_payment,
      bill_counterparty: bcp,
      account: account,
      from: account,
      creator: user,
      canceled_at: 1.day.ago,
      tp_status: 'canceled',
      send_date: 1.week.ago,
      due_date: 1.week.from_now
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
    it 'registers the bill payment if eligible' do
      expect_any_instance_of(
        Vault::Interfaces::Treasury::BillPayment
      ).to receive(:create).and_return OpenStruct.new(
                                    data: OpenStruct.new(id: 'bp_123')
                                  )
      expect(bp.canceled?).to eq true

      resp = subject.resolve(id: bp.id)
      expect(resp.errors).to eq []
      expect(resp.bill_payment.canceled?).to eq false
      expect(bp.reload.tp_id).to be_present
      expect(bp.send_date).to eq 1.day.from_now.to_date
    end

    it 'returns an error if the bill payment is not eligible' do
      bp.update(tp_status: 'error')
      resp = subject.resolve(id: bp.id)
      expect(resp.errors).to eq [
           {
             message: 'Cannot be brought online for payment',
             path: %w[attributes id]
           }
         ]
      expect(bp.reload.tp_status).to eq 'error'
    end
  end

  describe 'integration' do
    let(:query_string) do
      <<-GRAPHQL
        mutation remediateBillPayment($input: RemediateBillPaymentInput!) {
          remediateBillPayment(input: $input) {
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

    before do
      allow_any_instance_of(
        Vault::Interfaces::Treasury::BillPayment
      ).to receive(:create).and_return OpenStruct.new(
                                    data: OpenStruct.new(id: 'bp_123')
                                  )
    end

    context 'bill payment type' do
      let(:response) do
        mutation(
          query_string,
          variables: { input: { id: bp.id } }, context: { current_user: user }
        )
      end

      it 'should return the expected response' do
        expect(response.data['errors']).to eq nil
        expect(
          response.data['remediateBillPayment']['billPayment']['id']
        ).to eq bp.id.to_s
        expect(
          response.data['remediateBillPayment']['billPayment']['canceledAt']
        ).to eq nil
      end
    end
  end
end
