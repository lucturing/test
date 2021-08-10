require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::DeleteBillPayment do
  let(:account) { create(:account) }
  let!(:user) { account.users.first }
  let!(:bcp) do
    cp =
      create(:bill_counterparty, creator: user, account: account, tp_id: '123')
    cp.update(payment_method: 'check')
    cp
  end
  let(:bp) do
    create(
      :bill_payment,
      bill_counterparty: bcp,
      account: account,
      from: account,
      creator: user,
      tp_status: 'pending',
      send_date: 1.week.from_now,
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
    let!(:partner) { account.users.last }

    it 'marks the bill payment as canceled' do
      expect(bp.canceled?).to eq false

      resp = subject.resolve(id: bp.id)
      expect(resp.errors).to eq []
      expect(resp.bill_payment.canceled?).to eq true
    end

    it 'sends an alert to accounts other users' do
      expect { subject.resolve(id: bp.id) }.to change {
        partner
          .activity_events
          .where(event: Activity::Bills::Skipped::EVENT)
          .count
      }
    end

    it 'returns an error if the bill payment is no longer editable' do
      bcp.update(
        payment_method: 'check',
        tp_id: 'bcp_123',
        merchant_code: '123'
      )
      bp.update(send_date: Date.current)
      allow_any_instance_of(BillPayment).to receive(:editable?).and_return false
      resp = subject.resolve(id: bp.id)
      expect(resp.errors).to eq [
           {
             message:
               'This bill payment is no longer editable - it has been sent.',
             path: %w[attributes id]
           }
         ]
      expect(bp.reload.canceled?).to eq false
    end

    it 'returns an error if the bill cant be canceled' do
      expect_any_instance_of(BillPayment).to receive(:mark_canceled).with(
        canceler: user
      ).and_return false
      resp = subject.resolve(id: bp.id)
      expect(resp.errors).to eq [
           {
             message: 'This bill payment could not be canceled',
             path: %w[attributes id]
           }
         ]
    end
  end

  describe 'integration' do
    let(:query_string) { <<-GRAPHQL }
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

    context 'transaction type' do
      let(:response) do
        mutation(
          query_string,
          variables: {
            input: {
              id: bp.id
            }
          },
          context: {
            current_user: user
          }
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
