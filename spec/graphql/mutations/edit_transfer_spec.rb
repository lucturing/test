require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::EditTransfer do
  let(:to) { create(:account, :with_limits) }
  let!(:user) { to.users.first }
  let!(:from) { create(:counterparty, creator: user) }
  let(:args) do
    {
      amount_in_cents: 10_000,
      from_id: from.id,
      from_type: from.class.to_s,
      to_id: to.id,
      to_type: to.class.to_s,
      process_on: Date.current.iso8601,
      service: 'standard',
      process_now: false,
      notes: 'Hello i am note'
    }
  end
  let(:creator) { Transfers::Creator.new(data: args, user: user) }
  let(:xfer) { creator.create }

  let(:ctx) { { current_user: user } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

  before { Limits::Upserter.new(limited_object: to).process }

  describe '#resolve' do
    context 'user is not signed in' do
      let(:ctx) { { current_user: nil } }

      it 'returns an empty response' do
        expect(subject.resolve(id: xfer.id)).to eq OpenStruct.new(
             transfer: nil,
             errors: [
               { path: %w[attributes user], message: 'must be signed in' }
             ]
           )
      end
    end

    context 'with a logged in user' do
      it 'returns an error if the transfer cant by found' do
        expect(subject.resolve(id: 1234)).to eq OpenStruct.new(
             transfer: nil,
             errors: [
               { path: %w[attributes id], message: 'could not be found' }
             ]
           )
      end

      it 'returns an error if the amount_in_cents provided is 0' do
        expect(
          subject.resolve(id: xfer.id, amount_in_cents: 0)
        ).to eq OpenStruct.new(
             transfer: nil,
             errors: [
               {
                 path: %w[attributes amountInCents],
                 message: 'must not be zero'
               }
             ]
           )
      end

      context 'if the process date is today, and amount_in_cents provided exceeds balance' do
        let(:from) do
          create(
            :account,
            :with_limits,
            last_available_balance: 20_000,
            last_balance_updates_at: 1.minute.ago
          )
        end
        let(:user) { from.users.first }
        let(:to) { create(:counterparty, :check, creator: user) }

        it 'returns an error' do
          expect(xfer.id).to be_present
          from.update(last_available_balance: 200)
          expect(
            subject.resolve(id: xfer.id, amount_in_cents: 3000)
          ).to eq OpenStruct.new(
               transfer: nil,
               errors: [
                 {
                   path: %w[attributes amountInCents],
                   message:
                     'Your current balance is $2.00, and is not enough for this transfer.'
                 }
               ]
             )
        end
      end

      it 'returns an error if the amount_in_cents provided is over the limit' do
        expect(
          subject.resolve(id: xfer.id, amount_in_cents: 1_500_0000)
        ).to eq OpenStruct.new(
             transfer: nil,
             errors: [
               {
                 path: %w[attributes amountInCents],
                 message:
                   "This transfer will exceed your limit for #{xfer.process_on.strftime('%B %-d')}. Either edit the amount or move it to another day."
               }
             ]
           )
      end

      it 'returns an error if there is a velocity conflict' do
        msg =
          "This transfer will exceed your limit for #{
            xfer.process_on.strftime('%B %-d')
          }. Either edit the amount or move it to another day."
        expect(
          subject.resolve(id: xfer.id, amount_in_cents: 15_000_000)
        ).to eq OpenStruct.new(
             transfer: nil,
             errors: [{ path: %w[attributes amountInCents], message: msg }]
           )
        expect(xfer.reload.amount_in_cents).to_not eq 15_000_000
      end

      it 'returns an error if the updated xfer is valid but theres a conflict with the recurring' do
        rt =
          RecurringTransfer.create(
            from: xfer.from,
            to: xfer.to,
            frequency: 'monthly',
            amount_in_cents: 999_999,
            day_one: (xfer.process_on + 1.day).day,
            creator: user,
            account: to,
            provider: 'ach',
            limit_type: 'ach_debit'
          )
        xfer.update(process_on: xfer.process_on + 1.day)
        expect(
          subject.resolve(id: xfer.id, amount_in_cents: 100)
        ).to eq OpenStruct.new(
             transfer: nil,
             errors: [
               {
                 path: %w[attributes amountInCents],
                 message:
                   "This transfer will exceed your limit for #{
                     xfer.process_on.strftime('%B %-d')
                   }. Either edit the amount or move it to another day."
               }
             ]
           )
        expect(xfer.reload.amount_in_cents).to_not eq 100
      end
    end
  end

  describe 'integration' do
    let(:mutation_string) { <<-GRAPHQL }
      mutation editTransfer($input: EditTransferInput!) {
        editTransfer(input: $input) {
          transfer {
            id
            amountInCents
            notes
          }
          errors {
            path
            message
          }
        }
      }
      GRAPHQL
    let(:edit_args) do
      { id: xfer.id, amount_in_cents: 10_000, notes: 'hello there' }
    end

    let(:response) do
      mutation(mutation_string, variables: { input: edit_args }, context: ctx)
    end

    context 'with a transfer' do
      it 'should return the expected response' do
        xfer = response.data.dig('editTransfer', 'transfer')
        expect(xfer).to be_present
        expect(xfer['id']).to_not eq nil
        expect(xfer['amountInCents']).to eq 10_000
        expect(xfer['notes']).to eq 'hello there'
        expect(response.data.dig('editTransfer', 'errors')).to eq []
      end
    end
  end
end
