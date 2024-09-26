require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::CreateBill do
  # Choosing a date that is not the first or last of the month/near a weekend/holiday/etc. to avoid schedule flapping
  before { Timecop.freeze(Date.parse('2023-08-28')) }
  after { Timecop.return }

  let(:account) { create(:account, bill_reserve_window_days: 30) }
  let!(:user) { account.users.first }
  let!(:partner) { account.users.last }
  let(:trans) { create(:tran, account:) }
  let(:ctx) { { current_user: user } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }
  let!(:bill_autopay_feature) do
    create :team_feature, name: TeamFeature::SMART_BILLS
  end
  let(:args) do
    {
      emoji: '🌝',
      amount_in_cents: 10_000,
      frequency: 'monthly',
      day_one: 1,
      account_id: account.id,
      starts_on: Date.current.iso8601,
      name: 'Verizon',
      reserve_mode: 'manual',
      original_trans_id: trans.id,
      split_data: [
        { 'userId' => user.id.to_s, 'percentage' => 73 },
        { 'userId' => partner.id.to_s, 'percentage' => 27 }
      ].to_json,
      notes: 'This is a note'
    }
  end

  describe '#resolve' do
    context 'user is not signed in' do
      let(:ctx) { { current_user: nil } }

      it 'returns an empty response' do
        expect(subject.resolve(**args)).to eq OpenStruct.new(
          bill: nil,
          errors: [
            { path: %w[attributes user], message: 'must be signed in' }
          ],
          source_tx: nil
        )
      end
    end

    context 'with a logged in user' do
      it 'returns the expected bill if valid and persisted' do
        resp = subject.resolve(**args)
        expect(resp.bill).to_not be_nil
        expect(resp.bill.bill_reserve).to be_present
        expect(resp.errors).to be_empty
      end

      it 'allows a zero dollar bill to get created' do
        resp = subject.resolve(**args.merge(amount_in_cents: 0))
        expect(resp.bill).to_not be_nil
        expect(resp.bill.bill_payments).to_not be_empty
        expect(resp.errors).to be_empty
      end

      it 'returns formatted errors if theyre present' do
        args2 = args
        args2[:day_one] = 32
        resp = subject.resolve(**args2)
        expect(resp.bill).to eq nil
        expect(resp.errors).to eq [
          {
            path: %w[attributes dayOne],
            message: 'must be between 1 and 31'
          }
        ]
      end

      it 'also returns the source tx object' do
        tx = create(:tran, account:)
        args2 = args
        args[:original_trans_id] = tx.id
        resp = subject.resolve(**args2)
        expect(resp.bill.source).to eq tx
        expect(resp.errors).to eq []
        expect(resp.source_tx).to eq tx
        expect(tx.reload.bill_payment.bill_id).to eq resp.bill.id
      end
    end
  end

  describe 'integration' do
    let(:mutation_string) { <<-GRAPHQL }
      mutation createBill($input: CreateBillInput!) {
        createBill(input: $input) {
          bill {
            id
            emoji
            amountInCents
            frequency
            account {
              id
            }
            associatableBillPayments {
              id
            }
            billPayments {
              id
              dueDate
            }
            splitData {
              userId
              percentage
            }
            source {
              ... on Transaction {
                id
              }
            }
          }
          sourceTx {
            id
            billPaymentId
          }
        }
      }
    GRAPHQL
    let(:args) do
      {
        emoji: '🍁',
        amount_in_cents: 10_000,
        frequency: 'monthly',
        day_one: 1,
        account_id: account.id,
        starts_on: Date.current.iso8601,
        name: 'Verizon',
        reserve_mode: 'smart',
        original_trans_id: trans.id,
        split_data: [
          { 'userId' => user.id.to_s, 'percentage' => 73 },
          { 'userId' => partner.id.to_s, 'percentage' => 27 }
        ].to_json
      }
    end

    let(:response) do
      mutation(mutation_string, variables: { input: args }, context: ctx)
    end

    it 'should return the expected response' do
      bill = response.data.dig('createBill', 'bill')
      bill_record = Bill.find(response.data.dig('createBill', 'bill', 'id'))
      bp = bill_record.bill_payments.first
      bp2 = bill_record.bill_payments.second

      expect(bill).to eq(
        'id' => bill_record.id.to_s,
        'emoji' => '🍁',
        'frequency' => 'monthly',
        'amountInCents' => 10_000,
        'account' => {
          'id' => account.id.to_s
        },
        'billPayments' => [
          { 'dueDate' => bp.due_date.to_s, 'id' => bp.id.to_s },
          { 'dueDate' => bp2.due_date.to_s, 'id' => bp2.id.to_s }
        ],
        'splitData' => [
          { 'userId' => user.id.to_s, 'percentage' => 73 },
          { 'userId' => partner.id.to_s, 'percentage' => 27 }
        ],
        'source' => {
          'id' => trans.id.to_s
        },
        'associatableBillPayments' => [
          { 'id' => bp2.id.to_s },
          { 'id' => bp.id.to_s }
        ]
      )
    end
  end
end
