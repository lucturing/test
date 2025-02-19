require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::SkipBillPayment do
  let(:account) { create(:account) }
  let!(:user) { account.users.first }
  let(:bp) do
    create(
      :bill_payment,
      account:,
      status: 'pending',
      due_date: 1.week.from_now,
      bill: create(:bill, :skip_payment_creation, creator: user)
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

    it 'marks the bill payment as skipped' do
      expect(bp.skipped?).to eq false

      resp = subject.resolve(id: bp.id)
      expect(resp.errors).to eq []
      expect(resp.bill_payment.skipped?).to eq true
    end

    it 'sends an alert to accounts other users' do
      expect { subject.resolve(id: bp.id) }.to(change do
        partner
          .activity_events
          .where(event: Activity::Bills::Skipped::EVENT)
          .count
      end)
    end

    it 'returns an error if the bill payment is no longer editable' do
      bp.update(due_date: Date.current)
      allow_any_instance_of(BillPayment).to receive(:editable?).and_return false
      resp = subject.resolve(id: bp.id)
      expect(resp.errors).to eq [
        {
          message: 'This bill payment is no longer editable.',
          path: %w[attributes id]
        }
      ]
      expect(bp.reload.skipped?).to eq false
    end

    it 'returns an error if the bill cant be skipped' do
      expect_any_instance_of(BillPayment).to receive(:mark_skipped).with(
        skipped_by: user
      ).and_return false
      resp = subject.resolve(id: bp.id)
      expect(resp.errors).to eq [
        {
          message: 'This bill payment could not be skipped.',
          path: %w[attributes id]
        }
      ]
    end

    context 'reversion' do
      let(:resp) { subject.resolve(id: bp.id, revert: true) }

      it 'un-skips skipped payments' do
        bp.mark_skipped(skipped_by: user)
        expect { resp }.to change {
                             bp.reload.values_at(:skipped?,
                                                 :user_skipped_at,
                                                 :skipped_by_id)
                           }
          .from([true, a_kind_of(Time), user.id])
          .to([false, nil, nil])
      end

      it 'responds as expected' do
        expect(resp).to have_attributes(bill_payment: bp, errors: [])
      end

      it 'fails for autopayable bill payments' do
        bp.update!(payable: true)
        expect(resp.errors).to eq [
          {
            message: 'This bill payment could not be un-skipped.',
            path: %w[attributes id]
          }
        ]
      end

      it 'returns an issue if the payment isnt editable' do
        bp.canceled!
        expect(resp.errors).to eq [
          {
            message: 'This bill payment is no longer editable.',
            path: %w[attributes id]
          }
        ]
      end
    end
  end

  describe 'integration' do
    let(:query_string) { <<-GRAPHQL }
        mutation skipBillPayment($input: SkipBillPaymentInput!) {
          skipBillPayment(input: $input) {
            billPayment {
              id
              skippedAt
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
        Timecop.freeze(Time.current.beginning_of_minute) do
          expect(response.data).to eq(
            'skipBillPayment' => {
              'errors' => [],
              'billPayment' => {
                'id' => bp.id.to_s,
                'skippedAt' => Time.current.iso8601,
                'canceledAt' => nil
              }
            }
          )
        end
      end
    end
  end
end
