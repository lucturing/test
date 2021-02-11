require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::SkipTransfer do
  let(:to) { create(:account, cards_issued_at: Time.now.utc) }
  let!(:user) { to.users.first }
  let!(:from) { create(:counterparty, creator: user) }
  let(:ctx) { { current_user: user } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }
  let(:rt) do
    RecurringTransfers::Creator.new(
      data: {
        amount_in_cents: 10_000,
        frequency: 'yearly',
        day_one: 1.day.from_now.day,
        month_one: 1.day.from_now.month,
        from_id: from.id,
        from_type: from.class.to_s,
        to_id: to.id,
        to_type: to.class.to_s,
        starts_at: 1.year.from_now.to_date.iso8601
      },
      user: user,
      no_notify: true
    ).create
  end

  let(:xfer) { rt.transfers.order(:process_at).first }

  before do
    AccessibleCounterparty.create!(
      counterparty: from, user: user, added_by_id: user.id
    )
  end

  describe '#resolve' do
    context 'user is not signed in' do
      let(:ctx) { { current_user: nil } }

      it 'returns an empty response' do
        expect(
          subject.resolve(recurring_transfer_id: rt.id, transfer_id: xfer.id)
        ).to eq OpenStruct.new(
             recurring_transfer: nil,
             transfer: nil,
             errors: [
               { path: %w[attributes user], message: 'must be signed in' }
             ]
           )
      end
    end

    context 'with a logged in user' do
      it 'cancels the provided transfer' do
        expect(xfer.status).to_not eq 'canceled'
        response =
          subject.resolve(recurring_transfer_id: rt.id, transfer_id: xfer.id)
        expect(response.errors).to eq []
        expect(response.recurring_transfer.id).to eq rt.id
        expect(response.transfer.id).to eq xfer.id
        expect(response.transfer.status).to eq 'canceled'
        expect(xfer.reload.status).to eq 'canceled'
      end

      it 'creates the next transfer for the recurring' do
        expect(rt.transfers.length).to eq 1
        response =
          subject.resolve(recurring_transfer_id: rt.id, transfer_id: xfer.id)
        expect(rt.reload.transfers.length).to eq 2
        expect(rt.transfers.order(:process_at).last.process_at).to eq xfer
             .process_at + 1.year
      end
    end
  end

  describe 'integration' do
    let(:mutation_string) do
      <<-GRAPHQL
      mutation skipTransfer($input: SkipTransferInput!) {
        skipTransfer(input: $input) {
          transfer {
            id
            status
          }
          recurringTransfer {
            id
            nextTransfer {
              id
            }
          }
          errors {
            path
            message
          }
        }
      }
      GRAPHQL
    end
    let(:skip_args) { { recurring_transfer_id: rt.id, transfer_id: xfer.id } }

    let(:response) do
      mutation(mutation_string, variables: { input: skip_args }, context: ctx)
    end

    context 'with a transfer' do
      it 'should return the expected response' do
        xfer2 = response.data.dig('skipTransfer', 'transfer')
        expect(xfer2).to be_present
        expect(xfer2['id']).to eq xfer.id.to_s
        expect(xfer2['status']).to eq 'canceled'
        rt2 = response.data.dig('skipTransfer', 'recurringTransfer')
        expect(rt2['id']).to eq rt.id.to_s
        expect(rt2['nextTransfer']['id']).to_not eq nil
        expect(rt2['nextTransfer']['id']).to_not eq xfer.id.to_s
        expect(response.data.dig('skipTransfer', 'errors')).to eq []
      end
    end
  end
end
