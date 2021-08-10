require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::CreateBill do
  let(:account) { create(:account, bill_reserve_window_days: 30) }
  let!(:user) { account.users.first }
  let!(:partner) { account.users.last }
  let!(:bcp) do
    create(:bill_counterparty, creator: user, account: account, tp_id: nil)
  end
  let(:trans) { create(:tran, account: account) }
  let(:ctx) { { current_user: user } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

  let(:args) do
    {
      amount_in_cents: 10_000,
      frequency: 'monthly',
      day_one: 1,
      account_id: account.id,
      bill_counterparty_id: bcp.id,
      starts_on: Date.current.iso8601,
      name: 'Verizon',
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
        expect(subject.resolve(args)).to eq OpenStruct.new(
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
        resp = subject.resolve(args)
        expect(resp.bill).to_not be_nil
        expect(resp.errors).to be_empty
      end

      it 'allows a zero dollar bill to get created' do
        resp = subject.resolve(args.merge(amount_in_cents: 0))
        expect(resp.bill).to_not be_nil
        expect(resp.bill.bill_payments).to_not be_empty
        expect(resp.errors).to be_empty
      end

      it 'returns formatted errors if theyre present' do
        args2 = args
        args2[:day_one] = 32
        resp = subject.resolve(args2)
        expect(resp.bill).to eq nil
        expect(resp.errors).to eq [
             {
               path: %w[attributes dayOne],
               message: 'must be between 1 and 31'
             }
           ]
      end

      it 'also returns the source tx object' do
        tx = create(:tran, account: account)
        args2 = args
        args[:original_trans_id] = tx.id
        resp = subject.resolve(args2)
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
            amountInCents
            frequency
            billCounterparty {
              id
            }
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
        amount_in_cents: 10_000,
        frequency: 'monthly',
        day_one: 1,
        account_id: account.id,
        bill_counterparty_id: bcp.id,
        starts_on: Date.current.iso8601,
        name: 'Verizon',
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
      expect(bill).to be_present
      expect(bill['id']).to_not eq nil
      expect(bill['amountInCents']).to eq 10_000
      expect(bill['frequency']).to eq 'monthly'
      expect(bill.dig('account', 'id')).to eq account.id.to_s
      expect(bill.dig('billCounterparty', 'id')).to eq bcp.id.to_s
      expect(
        bill['billPayments'].select { |pmt|
          Date.parse(pmt['dueDate']) > Date.current
        }.length
      ).to eq 1
      expect(bill['splitData']).to eq [
           { 'userId' => user.id.to_s, 'percentage' => 73 },
           { 'userId' => partner.id.to_s, 'percentage' => 27 }
         ]
      expect(bill['source']['id']).to eq trans.id.to_s
      expect(response.data['createBill']['sourceTx']['id']).to eq trans.id.to_s
      expect(
        response.data['createBill']['sourceTx']['billPaymentId']
      ).to_not eq nil
      bp = bill['billPayments'].first
      expect(bill['associatableBillPayments']).to eq [{ 'id' => bp['id'] }]
    end
  end
end
