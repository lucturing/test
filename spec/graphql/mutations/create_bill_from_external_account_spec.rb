require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::CreateBillFromExternalAccount do
  let(:account) { create(:account) }
  let!(:user) { account.users.first }
  let(:partner) { account.users.last }
  let(:due_date) { 1.week.from_now.to_date }
  let(:external_account) do
    create(
      :external_account,
      account: account,
      creator: user,
      name: 'My CC',
      balance_in_cents: 10_000,
      next_payment_due_date: due_date
    )
  end
  let(:ctx) { { current_user: user } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

  let(:args) do
    {
      external_account_id: external_account.id,
      account_id: account.id,
      amount_basis: 'current',
      split_data: [
        { 'userId' => user.id.to_s, 'percentage' => 73 },
        { 'userId' => partner.id.to_s, 'percentage' => 27 }
      ].to_json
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
             ]
           )
      end
    end

    context 'with a logged in user' do
      it 'returns the expected bill if valid and persisted' do
        resp = subject.resolve(**args)
        expect(resp.errors).to be_empty
        expect(resp.bill).to_not be_nil
        expect(resp.bill.split_data).to eq [
             { 'userId' => user.id.to_s, 'percentage' => 73 },
             { 'userId' => partner.id.to_s, 'percentage' => 27 }
           ]
      end

      it 'allows the creation of a credit card bill currently with a $0 balance' do
        external_account.update(balance_in_cents: 0)
        resp = subject.resolve(**args)
        expect(resp.errors).to be_empty
        expect(resp.bill).to_not be_nil
        expect(resp.bill.bill_payments.first.amount_in_cents).to eq 0
      end

      it 'returns formatted errors if theyre present' do
        args2 = args
        args2[:account_id] = create(:account).id
        resp = subject.resolve(**args2)
        expect(resp.bill).to eq nil
        expect(resp.errors).to eq [
             {
               path: %w[attributes accountId],
               message: 'must be accessible by the user'
             }
           ]
      end

      it 'returns an error if a custom amount is specified but not provided' do
        args[:amount_basis] = 'other'
        expect(subject.resolve(**args)).to eq OpenStruct.new(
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

      it 'returns an error if a custom amount is specified but not valid' do
        args[:amount_basis] = 'other'
        args[:amount_in_cents] = -12_345
        expect(subject.resolve(**args)).to eq OpenStruct.new(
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

      context 'when next due date is blank' do
        let(:external_account) do
          create(
            :external_account,
            account: account,
            creator: user,
            name: 'My CC',
            balance_in_cents: 10_000,
            next_payment_due_date: nil
          )
        end

        it 'returns an error if a custom date is not specified' do
          expect(subject.resolve(**args)).to eq OpenStruct.new(
               bill: nil,
               errors: [
                 {
                   path: %w[attributes amountBasis],
                   message:
                     'It looks like weʼre missing some information from your bank. Please try to link this card again later.'
                 }
               ]
             )
        end
      end
    end
  end

  describe 'integration' do
    let(:mutation_string) { <<-GRAPHQL }
      mutation createBillFromExternalAccount($input: CreateBillFromExternalAccountInput!) {
        createBillFromExternalAccount(input: $input) {
          bill {
            id
            amountInCents
            frequency
            dayOne
            name
            reserveMode
            account {
              id
            }
            sourceId
            sourceType
            source {
              ... on ExternalAccount {
                id
              }
              ... on Transaction {
                id
              }
            }
            billPayments {
              id
            }
            splitData {
              userId
              percentage
            }
            billCounterparty {
              id
              name
            }
          }
        }
      }
      GRAPHQL
    let(:args) do
      {
        external_account_id: external_account.id,
        account_id: account.id,
        amount_basis: 'current',
        name: 'Booyah',
        reserve_mode: 'manual'
      }
    end

    let(:response) do
      mutation(mutation_string, variables: { input: args }, context: ctx)
    end

    it 'should return the expected response' do
      bill = response.data.dig('createBillFromExternalAccount', 'bill')
      expect(bill).to be_present
      expect(bill['id']).to_not eq nil
      expect(bill['amountInCents']).to eq 10_000
      expect(bill['frequency']).to eq 'monthly'
      expect(bill['name']).to eq 'Booyah'
      expect(bill['dayOne']).to eq due_date.day
      expect(bill.dig('account', 'id')).to eq account.id.to_s
      expect(bill['billPayments'].length).to eq 1
      expect(bill['splitData']).to eq []
      expect(bill['reserveMode']).to eq 'manual'
      expect(bill['sourceId']).to eq external_account.id.to_s
      expect(bill['sourceType']).to eq 'ExternalAccount'
      expect(bill['source']['id']).to eq external_account.id.to_s
      expect(bill.dig('billCounterparty', 'id')).to be_blank
      expect(bill.dig('billCounterparty', 'name')).to be_blank
    end
  end
end
