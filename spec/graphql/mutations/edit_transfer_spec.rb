require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::EditTransfer do
  let(:to) { create(:account) }
  let!(:user) { to.users.first }
  let!(:from) { create(:counterparty, creator: user) }
  let(:args) do
    {
      amount_in_cents: 10_000,
      from_id: from.id,
      from_type: from.class.to_s,
      to_id: to.id,
      to_type: to.class.to_s,
      process_at: 10.minutes.from_now.iso8601,
      service: 'standard',
      process_now: false,
      notes: 'Hello i am note'
    }
  end
  let(:creator) { Transfers::Creator.new(data: args, user: user) }
  let(:xfer) { creator.create }

  let(:ctx) { { current_user: user } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }
  before do
    AccessibleCounterparty.create!(
      counterparty: from, user: user, added_by_id: user.id
    )
    allow_any_instance_of(Account).to receive(:issue_cards).and_return true
  end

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
                 path: %w[attributes amountInCents], message: 'must not be zero'
               }
             ]
           )
      end

      it 'returns an error if the amount_in_cents provided is over the limit' do
        expect(
          subject.resolve(id: xfer.id, amount_in_cents: 1_500_000)
        ).to eq OpenStruct.new(
             transfer: nil,
             errors: [
               {
                 path: %w[attributes amountInCents],
                 message:
                   'This ACH will exceed your $10,000.00 daily limit. Change the send date or lower the amount.'
               }
             ]
           )
      end

      it 'returns an error if there is a velocity conflict' do
        checker = Accounts::TransferConflictChecker.new(obj: xfer)
        conflict_time = Time.now.utc
        expect(checker).to receive(:conflicts).at_least(2).times.and_return [
                                                           conflict_time
                                                         ]
        expect(Accounts::TransferConflictChecker).to receive(:new).with(
          obj: xfer
        ).and_return checker
        expect(
          subject.resolve(id: xfer.id, amount_in_cents: 50_000)
        ).to eq OpenStruct.new(
             transfer: nil,
             errors: [
               {
                 path: %w[attributes amountInCents],
                 message:
                   "Because of your upcoming transfer on #{
                     conflict_time.strftime('%B %e')
                   } it exceeds your daily transfer limit of $10,000.00. Either edit the amount or move it to another day."
               }
             ]
           )
        expect(xfer.reload.amount_in_cents).to_not eq 50_000
      end

      it 'returns an error if the updated xfer is valid but theres a conflict with the recurring' do
        rt = RecurringTransfer.new(from: xfer.from, to: xfer.to)
        expect_any_instance_of(Transfer).to receive(:recurring_transfer)
          .at_least(1).time.and_return rt

        conflict_time = Time.now.utc
        checker = Accounts::TransferConflictChecker.new(obj: xfer)
        expect(checker).to receive(:conflicts).at_least(1).time.and_return [
                                                          conflict_time
                                                        ]
        expect(subject).to receive(:recurring_transfer_checker).with(rt)
          .at_least(1).time.and_return checker

        expect(
          subject.resolve(id: xfer.id, amount_in_cents: 50_000)
        ).to eq OpenStruct.new(
             transfer: nil,
             errors: [
               {
                 path: %w[attributes amountInCents],
                 message:
                   "Because of your upcoming transfer on #{
                     conflict_time.strftime('%B %e')
                   } it exceeds your daily transfer limit of $10,000.00. Either edit the amount or move it to another day."
               }
             ]
           )
        expect(xfer.reload.amount_in_cents).to_not eq 50_000
        expect(rt.persisted?).to eq false
      end
    end
  end

  describe 'integration' do
    let(:mutation_string) do
      <<-GRAPHQL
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
    end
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
