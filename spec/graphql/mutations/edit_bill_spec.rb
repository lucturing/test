require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::EditBill do
  let(:account) { create(:account) }
  let!(:user) { account.users.first }
  let(:partner) { account.users.last }

  let(:bill) do
    create(
      :bill,
      account:,
      creator: user,
      starts_on: Date.current,
      amount_in_cents: 10_000,
      frequency: 'monthly'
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
    it 'updates the amount for existing payments' do
      orig_pmt = bill.bill_payments.not_canceled.first
      expect(orig_pmt.amount_in_cents).to eq 10_000
      expect(bill.bill_payments.pluck(:id)).to eq [orig_pmt.id]
      resp = subject.resolve(id: bill.id, amount_in_cents: 12_345)
      expect(resp.errors).to eq []
      expect(resp.bill.amount_in_cents).to eq 12_345
      expect(orig_pmt.reload.amount_in_cents).to eq 12_345
      expect(resp.bill.bill_payments.not_canceled.pluck(:id)).to(
        eq [orig_pmt.id]
      )
    end
  end

  context 'when editing amount basis' do
    it 'returns an error if the amount basis is custom but the amount isnt specified' do
      expect(
        subject.resolve(id: bill.id, amount_basis: 'other')
      ).to eq OpenStruct.new(
        bill: nil,
        errors: [
          {
            path: %w[attributes amountInCents],
            message:
              'must be a positive amount in cents when choosing a custom amount'
          }
        ]
      )
    end
  end

  context 'when updating the day one of a monthly bill' do
    it 'raises an error if the day is invalid' do
      expect(subject.resolve(id: bill.id, day_one: 32)).to eq OpenStruct.new(
        bill:,
        errors: [
          {
            path: %w[attributes dayOne],
            message: 'must be between 1 and 31'
          }
        ]
      )
    end

    # it 'updates the day, cancels existing payment, and issues a new one for a valid day' do
    #   expect(bill.day_one).to_not eq 27
    #   expect(bill.bill_payments.count).to eq 1
    #   expect(bill.bill_payments.first.due_date.day).to eq bill.day_one
    #   resp = subject.resolve(id: bill.id, day_one: 27)
    #   expect(resp.errors).to eq []
    #   expect(resp.bill.day_one).to eq 27
    #   expect(resp.bill.bill_payments.count).to eq 2
    #   expect(resp.bill.bill_payments.not_canceled.first.due_date.day).to eq 27
    # end
    context 'when changes should applied from today' do
      let(:today) { Date.parse('2023-02-08') }
      let(:starts_on) { today }
      let(:params) { { id: bill.id, day_one: 27, starts_on: } }

      it 'updates the bill' do
        Timecop.freeze(today) do
          expect { subject.resolve(**params) }.to change {
                                                    bill.reload.values_at(
                                                      :day_one, :starts_on
                                                    )
                                                  }
            .from([1, today])
            .to([27, starts_on])
        end
      end

      it 'updates bill payments going forward from starts_on' do
        Timecop.freeze(today) do
          expect(bill.bill_payments.pluck(:status, :due_date)).to eq [
            ['pending', Date.parse('2023-03-01')]
          ]
          subject.resolve(**params)
          expect(
            bill.reload.bill_payments.pluck(:status, :due_date)
          ).to match_array(
            [
              ['pending', Date.parse('2023-02-27')],
              ['canceled', Date.parse('2023-03-01')]
            ]
          )
        end
      end
    end

    context 'when changes should applied in the future' do
      let(:today) { Date.parse('2023-02-08') }
      let(:starts_on) { Date.parse('2023-02-27') }
      let(:params) { { id: bill.id, day_one: 27, starts_on: } }

      it 'updates the bill' do
        Timecop.freeze(today) do
          expect { subject.resolve(**params) }.to(
            change do
              bill.reload.values_at(
                :day_one, :starts_on
              )
            end
           .from([1, today])
           .to([27, starts_on])
          )
        end
      end

      it 'updates bill payments going forward from starts_on' do
        Timecop.freeze(today) do
          expect { subject.resolve(**params) }.to(
            change do
              bill.bill_payments.pluck(
                :status, :due_date
              )
            end
            .from([['pending', Date.parse('2023-03-01')]])
            .to(
              an_array_matching(
                [
                  ['canceled', Date.parse('2023-03-01')],
                  ['pending', starts_on],
                  ['pending', starts_on + 1.month]
                ]
              )
            )
          )
        end
      end
    end
  end

  context 'when updating reserve mode' do
    let!(:flex_bill) do
      create :bill, reserve_mode: 'manual', account:, creator: user
    end

    it 'updates the reserve mode and converts the bill to flex' do
      expect do
        subject.resolve(id: bill.id, reserve_mode: 'manual')
      end.to change { bill.reload.reserve_mode }.from('smart').to('manual')

      expect(bill.bill_reserve).to be_present
      expect(bill.bill_reserve.archived_at?).to be false
    end

    it 'updates the reserve mode and converts the bill to smart' do
      expect do
        subject.resolve(id: flex_bill.id, reserve_mode: 'smart')
      end.to change { flex_bill.reload.reserve_mode }.from('manual').to('smart')

      expect(flex_bill.bill_reserve.archived_at?).to be true
    end
  end

  context 'when updating more date fields' do
    pending
  end

  describe 'integration' do
    let(:query_string) { <<-GRAPHQL }
        mutation editBill($input: EditBillInput!) {
          editBill(input: $input) {
            bill {
              id
              amountInCents
              amountBasis
              splitData {
                userId
                percentage
              }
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
              id: bill.id,
              amount_in_cents: 54_321,
              amount_basis: 'current',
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
        b = response.data['editBill']['bill']
        expect(b['id']).to eq bill.id.to_s
        expect(b['amountInCents']).to eq 54_321
        expect(b['amountBasis']).to eq 'current'
        expect(b['splitData']).to eq [
          { 'userId' => user.id.to_s, 'percentage' => 73 },
          { 'userId' => partner.id.to_s, 'percentage' => 27 }
        ]
      end
    end
  end
end
