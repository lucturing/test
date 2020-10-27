require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::CreateRecurringTransfer do
  let(:to) { create(:account) }
  let!(:user) { to.users.first }
  let!(:from) { create(:counterparty, creator: user) }
  let(:ctx) { { current_user: user } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

  let(:args) do
    {
      amount_in_cents: 10_000,
      frequency: 'monthly',
      day_one: 1,
      from_id: from.id,
      from_type: from.class.to_s,
      to_id: to.id,
      to_type: to.class.to_s,
      starts_at: 1.month.from_now.iso8601
    }
  end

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
        expect(subject.resolve(args)).to eq OpenStruct.new(
             recurring_transfer: [],
             errors: [
               { path: %w[attributes user], message: 'must be signed in' }
             ]
           )
      end
    end

    context 'with a logged in user' do
      it 'returns the expected recurring transfer if valid and persisted' do
        resp = subject.resolve(args)
        expect(resp.recurring_transfer).to_not be_nil
        expect(resp.errors).to be_empty
      end

      it 'returns formatted errors if theyre present' do
        args2 = args
        args2[:day_one] = 32
        resp = subject.resolve(args2)
        expect(resp.recurring_transfer).to eq nil
        expect(resp.errors).to eq [
             {
               path: %w[attributes dayOne], message: 'must be between 1 and 31'
             }
           ]
      end

      it 'pass the bill info notification param into the creator' do
        expect(RecurringTransfers::Creator).to receive(:new).with(
          data: args, user: user, bill_info_notification: false
        ).and_call_original
        subject.resolve(args)
        expect(RecurringTransfers::Creator).to receive(:new).with(
          data: args, user: user, bill_info_notification: true
        ).and_call_original
        subject.resolve(args.merge(bill_info_partner_notify: true))
      end
    end
  end

  describe 'integration' do
    let(:mutation_string) do
      <<-GRAPHQL
      mutation createRecurringTransfer($input: CreateRecurringTransferInput!) {
        createRecurringTransfer(input: $input) {
          recurringTransfer {
            id
            amountInCents
            frequency
            nextTransfer {
              id
              processAt
            }
          }
        }
      }
      GRAPHQL
    end
    let(:args) do
      {
        amount_in_cents: 10_000,
        frequency: 'monthly',
        day_one: 1,
        from_id: from.id,
        from_type: from.class.to_s,
        to_id: to.id,
        to_type: to.class.to_s,
        starts_at: 1.month.from_now.iso8601
      }
    end

    let(:response) do
      mutation(mutation_string, variables: { input: args }, context: ctx)
    end

    it 'should return the expected response' do
      xfer = response.data.dig('createRecurringTransfer', 'recurringTransfer')
      expect(xfer).to be_present
      expect(xfer['id']).to_not eq nil
      expect(xfer['amountInCents']).to eq 10_000
      expect(xfer['frequency']).to eq 'monthly'
      expect(xfer.dig('nextTransfer', 'id')).to_not eq nil
      expect(xfer.dig('nextTransfer', 'processAt')).to_not eq nil
    end
  end
end
