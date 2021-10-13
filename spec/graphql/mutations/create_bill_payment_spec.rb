require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::CreateBillPayment do
  let(:account) { create(:account) }
  let(:user) { account.users.first }
  let(:bcp) do
    create(:bill_counterparty, account: account, creator: user, tp_id: 'abc123')
  end

  let(:ctx) { { current_user: user } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

  let(:bp_args) do
    {
      amount_in_cents: 50_000,
      send_date: 1.week.from_now.strftime('%Y-%m-%d'),
      memo: 'booyah',
      account_id: account.id,
      bill_counterparty_id: bcp.id
    }
  end

  describe '#resolve' do
    context 'without an authenticated user' do
      let(:ctx) { {} }

      it 'returns an error response' do
        expect(subject.resolve(bp_args)).to eq OpenStruct.new(
             bill_payment: nil,
             send_status: nil,
             errors: [
               { path: %w[attributes user], message: 'must be signed in' }
             ]
           )
      end
    end

    context 'with an authenticated user' do
      before do
        allow_any_instance_of(
          Vault::Interfaces::Treasury::BillPayment
        ).to receive(:create).and_return OpenStruct.new(
                                      data: OpenStruct.new(id: 'bp123')
                                    )
      end
      it 'returns an error if the account doesnt belong to the user' do
        account2 = create(:account)
        expect(
          subject.resolve(bp_args.merge(account_id: account2.id))
        ).to eq OpenStruct.new(
             bill_payment: nil,
             send_status: nil,
             errors: [
               {
                 path: %w[attributes accountId],
                 message:
                   "Sorry, we're having trouble scheduling this payment. If the problem persists, please reach out to your concierge."
               }
             ]
           )
      end

      it 'returns an error if the bill counterparty doesnt belong to the account' do
        user.set_owner_id_for_account(account, 'abc123')
        bcp.update(account: create(:account))
        expect(subject.resolve(bp_args)).to eq OpenStruct.new(
             bill_payment: nil,
             send_status: nil,
             errors: [
               {
                 path: %w[attributes billCounterparty],
                 message: 'Cannot be accessed by the user'
               }
             ]
           )
      end

      it 'returns an error if the amount is under the limit' do
        user.set_owner_id_for_account(account, 'abc123')
        expect(
          subject.resolve(bp_args.merge(amount_in_cents: 499))
        ).to eq OpenStruct.new(
             bill_payment: nil,
             send_status: nil,
             errors: [
               {
                 path: %w[attributes amountInCents],
                 message:
                   'Amount must be at least $5 for us to send this check on your behalf.'
               }
             ]
           )
      end

      it 'returns an error if the amount is over the limit' do
        user.set_owner_id_for_account(account, 'abc123')
        expect(
          subject.resolve(bp_args.merge(amount_in_cents: 1_000_001))
        ).to eq OpenStruct.new(
             bill_payment: nil,
             send_status: nil,
             errors: [
               {
                 path: %w[attributes amountInCents],
                 message:
                   'Amount exceeds the $10,000 limit for mailing a check.'
               }
             ]
           )
      end

      it 'creates a new bill payment when valid' do
        user.set_owner_id_for_account(account, 'abc123')
        response = subject.resolve(bp_args)
        expect(response.errors).to eq []
        bp = response.bill_payment
        expect(bp.id).to_not eq nil
        expect(bp.memo).to eq bp_args[:memo]
        expect(bp.account).to eq account
        expect(bp.amount_in_cents).to eq bp_args[:amount_in_cents]
        expect(bp.bill_counterparty).to eq bcp
        expect(bp.from).to eq account
      end

      it 'returns errors if the creator cannot create it' do
        response = subject.resolve(bp_args)
        expect(response.bill_payment).to eq nil
        expect(response.send_status).to eq nil
        expect(response.errors).to eq [
             {
               path: %w[attributes user],
               message: 'Is not ready to make bill payments'
             }
           ]
      end
    end
  end

  describe 'integration' do
    let(:mutation_string) { <<-GRAPHQL }
      mutation createBillPayment($input: CreateBillPaymentInput!) {
        createBillPayment(input: $input) {
          billPayment {
            id
            amountInCents
            editable
            error
            fromId
            fromType
            from {
              ... on Account {
                id
              }
              ... on Goal {
                id
              }
            }
            memo
            processedAt
            sendDate
            tpStatus
            deliverByDate
            account {
              id
            }
            billCounterparty {
              id
            }
            creator {
              id
            }
            canceler {
              id
            }
            canceledAt
            transaction {
              id
            }
          }

          errors {
            path
            message
          }

          sendStatus
        }
      }
      GRAPHQL

    let(:response) do
      mutation(mutation_string, variables: { input: bp_args.dup }, context: ctx)
    end

    before do
      user.set_owner_id_for_account(account, 'p123')
      allow_any_instance_of(
        Vault::Interfaces::Treasury::BillPayment
      ).to receive(:create).and_return OpenStruct.new(
                                    data:
                                      OpenStruct.new(
                                        id: 'bp123',
                                        status: 'submitted',
                                        deliver_by_date: '2020-10-10'
                                      )
                                  )
    end

    it 'should return the expected response for a scheduled payment' do
      bp = response.data.dig('createBillPayment', 'billPayment')
      expect(bp['id']).to_not eq nil
      expect(bp['amountInCents']).to eq bp_args[:amount_in_cents]
      expect(bp['memo']).to eq bp_args[:memo]
      expect(bp['processedAt']).to_not eq nil
      expect(bp['sendDate']).to eq bp_args[:send_date]
      expect(bp['tpStatus']).to eq 'submitted'
      expect(bp['account']['id']).to eq account.id.to_s
      expect(bp['billCounterparty']['id']).to eq bcp.id.to_s
      expect(bp['creator']['id']).to eq user.id.to_s
      expect(bp['canceler']).to eq nil
      expect(bp['canceledAt']).to eq nil
      expect(bp['deliverByDate']).to eq '2020-10-10'
      expect(bp['transaction']).to eq nil
      expect(
        response.data.dig('createBillPayment', 'sendStatus')
      ).to eq 'scheduled'
    end

    it 'returns sendStatus as sent if mail date is today' do
      r =
        mutation(
          mutation_string,
          variables: {
            input:
              bp_args.dup.merge(send_date: Date.current.strftime('%Y-%m-%d'))
          },
          context: ctx
        )
      expect(r.data.dig('createBillPayment', 'billPayment')).to_not eq nil
      expect(r.data.dig('createBillPayment', 'sendStatus')).to eq 'sent'
    end
  end
end
