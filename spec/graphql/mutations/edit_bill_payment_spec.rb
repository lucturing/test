require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::EditBillPayment do
  let(:account) { create(:account, :with_limits) }
  let!(:user) { account.users.first }
  let(:partner) { account.users.last }

  let(:bill) do
    create(
      :bill,
      account: account,
      creator: user,
      amount_in_cents: 10_000,
      frequency: 'monthly'
    )
  end
  let(:pmt) { bill.bill_payments.first }

  let(:ctx) { { current_user: user } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

  context 'user is not signed in' do
    let(:ctx) { { current_user: nil } }

    it 'returns an error response' do
      expect(subject.resolve(id: pmt.id)).to eq OpenStruct.new(
           bill_payment: nil,
           errors: [{ path: %w[attributes user], message: 'must be signed in' }]
         )
    end
  end

  context 'user is signed in' do
    it 'returns an error if the pmt cant be found' do
      expect(subject.resolve(id: 12_345)).to eq OpenStruct.new(
           bill_payment: nil,
           errors: [{ path: %w[attributes id], message: 'could not be found' }]
         )
    end

    it 'returns an error if the amount is zero' do
      expect(subject.resolve(id: pmt.id, amount_in_cents: 0)).to eq OpenStruct
           .new(
           bill_payment: nil,
           errors: [
             {
               path: %w[attributes amountInCents],
               message: 'Must be a positive amount.'
             }
           ]
         )
    end

    context 'autopay bills', :include_vault_client do
      let(:bill) do
        create(
          :bill,
          :autopay,
          account: account,
          creator: user,
          amount_in_cents: 10_000,
          frequency: 'monthly'
        )
      end

      it 'successfully updates the amount' do
        expect { subject.resolve(id: pmt.id, amount_in_cents: 123) }.to(
          change { [pmt.reload.amount_in_cents, pmt.user_edited_amount] }.to(
            [123, true]
          )
        )
      end

      it 'successfully updates the due date' do
        expect { subject.resolve(id: pmt.id, due_date: 1.day.from_now.to_date) }
          .to(
          change { [pmt.reload.due_date, pmt.user_edited_due_date] }.to(
            [1.day.from_now.to_date, true]
          )
        )
      end

      it 'does not error' do
        expect(
          subject.resolve(id: pmt.id, amount_in_cents: 123)
        ).to have_attributes(errors: [])
      end

      it 'updates the transfer' do
        expect { subject.resolve(id: pmt.id, amount_in_cents: 123) }.to(
          change { pmt.reload.transfer&.amount_in_cents }.to(123)
        )
      end

      context 'new payment amount would exceed limits' do
        let!(:existing_transfer) do
          create :transfer,
                 :ach_credit,
                 creator: user,
                 account: account,
                 amount_in_cents: 1_000_000,
                 process_on: pmt.due_date
        end

        it 'does not update the payment' do
          expect { subject.resolve(id: pmt.id, amount_in_cents: 123) }.to_not(
            change { [pmt.reload.amount_in_cents, pmt.user_edited_amount] }
          )
        end

        it 'returns errors' do
          expect(
            subject.resolve(id: pmt.id, amount_in_cents: 123)
          ).to have_attributes(
            errors: [
              {
                message:
                  "This payment will exceed your limit for #{pmt.due_date.strftime('%B %-d')}. Either edit the amount or move it to another day.",
                path: %w[attributes amountInCents]
              }
            ]
          )
        end
      end

      context 'new payment due date would exceed limits' do
        let!(:existing_transfer) do
          create :transfer,
                 :ach_credit,
                 creator: user,
                 account: account,
                 amount_in_cents: 1_000_000,
                 process_on: 1.day.from_now.to_date
        end

        it 'does not update the payment' do
          expect do
            subject.resolve(id: pmt.id, due_date: 1.day.from_now.to_date)
          end.to_not(
            change { [pmt.reload.amount_in_cents, pmt.user_edited_amount] }
          )
        end

        # TODO: lmao this spec fails on the last day of the month after midnight UTC because bill
        # payments are created by the factory with the first day of the month as the due date by default
        it 'returns errors' do
          expect(
            subject.resolve(id: pmt.id, due_date: 1.day.from_now.to_date)
          ).to have_attributes(
            errors: [
              {
                message:
                  "This payment will exceed your limit for #{1.day.from_now.to_date.strftime('%B %-d')}. Either edit the amount or move it to another day.",
                path: %w[attributes amountInCents]
              }
            ]
          )
        end
      end
    end

    context 'tracked bills' do
      it 'returns an error if the payment is no longer editable' do
        expect_any_instance_of(BillPayment).to receive(
          :editable?
        ).and_return false
        expect(
          subject.resolve(id: pmt.id, amount_in_cents: 12_345)
        ).to eq OpenStruct.new(
             bill_payment: nil,
             errors: [
               {
                 path: %w[attributes id],
                 message: 'This bill payment is no longer editable.'
               }
             ]
           )
      end

      it 'successfully updates the amount' do
        expect(pmt.amount_in_cents).to_not eq 123
        expect(pmt.user_edited_amount).to eq false
        r = subject.resolve(id: pmt.id, amount_in_cents: 123)
        expect(r.errors).to eq []
        expect(r.bill_payment.amount_in_cents).to eq 123
        expect(pmt.reload.user_edited_amount).to eq true
      end

      it 'successfully updates notes' do
        r = subject.resolve(id: pmt.id, notes: 'hi there')
        expect(r.errors).to eq []
        expect(r.bill_payment.bill.notes).to eq 'hi there'
      end
    end
  end

  describe 'integration' do
    let(:query_string) { <<-GRAPHQL }
    mutation editBillPayment($input: EditBillPaymentInput!) {
      editBillPayment(input: $input) {
        billPayment {
          id
          amountInCents
          bill {
            notes
            splitData {
                  userId
                  percentage
                }
              }
            }
            errors {
              path
              message
            }
          }
        }
      GRAPHQL

    context 'bill payment type' do
      let(:response) do
        mutation(
          query_string,
          variables: {
            input: {
              id: pmt.id,
              amount_in_cents: 54_321,
              notes: 'Hi there',
              split_data: [
                { 'userId' => user.id.to_s, 'percentage' => 73 },
                { 'userId' => partner.id.to_s, 'percentage' => 27 }
              ].to_json
            }
          },
          context: {
            current_user: user
          }
        )
      end

      it 'should return the expected response' do
        expect(response.data['errors']).to eq nil
        b = response.data['editBillPayment']['billPayment']
        expect(b['id']).to eq pmt.id.to_s
        expect(b['amountInCents']).to eq 54_321
        expect(b.dig('bill', 'notes')).to eq 'Hi there'
      end
    end
  end
end
