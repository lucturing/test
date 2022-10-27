require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::CreateRecurringTransfer do
  let(:to) { create(:account, :with_limits) }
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
    allow_any_instance_of(Account).to receive(:issue_cards).and_return true
  end

  describe '#resolve' do
    context 'user is not signed in' do
      let(:ctx) { { current_user: nil } }

      it 'returns an empty response' do
        expect(subject.resolve(**args)).to eq OpenStruct.new(
             recurring_transfer: nil,
             first_transfer: nil,
             errors: [
               { path: %w[attributes user], message: 'must be signed in' }
             ]
           )
      end
    end

    context 'with a logged in user' do
      it 'returns the expected recurring transfer if valid and persisted' do
        resp = subject.resolve(**args)
        expect(resp.errors).to be_empty
        expect(resp.recurring_transfer).to_not be_nil
        expect(resp.first_transfer).to eq resp.recurring_transfer.transfers
             .first
      end

      it 'returns formatted errors if theyre present' do
        resp = subject.resolve(**args.merge(day_one: 32))
        expect(resp.recurring_transfer).to eq nil
        expect(resp.first_transfer).to eq nil
        expect(resp.errors).to eq [
             {
               path: %w[attributes dayOne],
               message: 'must be between 1 and 31'
             }
           ]
      end

      context 'with an optional idempotency key' do
        it 'aborts the recurring transfer creation process if a dupe ikey is used' do
          subject.resolve(**args.merge(idempotency_key: 'abc123'))

          expect(
            subject.resolve(**args.merge(idempotency_key: 'abc123'))
          ).to eq OpenStruct.new(
               recurring_transfer: nil,
               first_transfer: nil,
               errors: [
                 {
                   path: %w[attributes idempotencyKey],
                   message:
                     'Sorry, it looks like this was a duplicate attempt. Please restart your app and try again'
                 }
               ]
             )
        end
      end

      context 'when another xfer exists for conflict checking' do
        let!(:xfer) do
          create(
            :transfer,
            from: from,
            to: to,
            amount_in_cents: 52_500,
            creator: user,
            process_on: 1.month.from_now.beginning_of_month
          )
        end

        it 'returns the expected recurring transfer if valid and persisted' do
          resp = subject.resolve(**args)
          expect(resp.errors).to be_empty
          expect(resp.recurring_transfer).to_not be_nil
          expect(resp.first_transfer).to eq resp.recurring_transfer.transfers
               .first
        end
      end

      context 'when another xfer exists on the same day that violates the limit' do
        let(:expected_first_date) do
          RecurringSchedule
            .new(
              obj:
                RecurringTransfer.new(
                  frequency: args[:frequency],
                  day_one: args[:day_one],
                  starts_at: Date.parse(args[:starts_at])
                )
            )
            .list
            .first
        end
        let!(:xfer) do
          create(
            :transfer,
            from: from,
            to: to,
            amount_in_cents: 999_999,
            creator: user,
            process_on: expected_first_date
          )
        end

        it 'returns the expected error and doesnt safe the recurring transfer' do
          resp = subject.resolve(**args)
          expect(resp.errors).to eq [
               {
                 message:
                   "This transfer will exceed your limit on #{expected_first_date.strftime('%B %e')}. Either edit the amount or move it to another day.",
                 path: %w[attributes amountInCents]
               }
             ]
          expect(resp.recurring_transfer).to eq nil
        end
      end
    end
  end

  describe 'integration' do
    let(:mutation_string) { <<-GRAPHQL }
      mutation createRecurringTransfer($input: CreateRecurringTransferInput!) {
        createRecurringTransfer(input: $input) {
          recurringTransfer {
            id
            amountInCents
            dayOne
            dayTwo
            monthOne
            monthTwo
            frequency
            nextTransfer {
              id
              processOn
              processAt
            }
          }
        }
      }
      GRAPHQL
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
      expect(xfer.dig('nextTransfer', 'processOn')).to_not eq nil
      expect(xfer.dig('nextTransfer', 'processAt')).to_not eq nil
    end
  end
end
