require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::Admin::ProcessTransfer do
  let(:admin) { create(:admin) }
  let(:account) { create(:account, last_current_balance: 100_00) }
  let(:goal) { create(:goal, account: account, creator: account.users.first) }
  let(:xfer) do
    create(
      :transfer,
      from: account,
      to: goal,
      amount_in_cents: 1,
      creator: account.users.first,
      process_on: 1.week.from_now
    )
  end
  let(:ctx) { { current_admin: admin } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }
  let(:mutate) { subject.resolve(id: xfer.id) }

  describe '#resolve' do
    context 'without an authenticated admin' do
      let(:ctx) { {} }

      it 'returns an error response' do
        expect(mutate).to eq OpenStruct.new(
             transfer: nil,
             errors: [
               { path: %w[attributes admin], message: 'must be logged in' }
             ]
           )
      end
    end

    context 'with an authenticated admin' do
      context 'if the xfer is a wire' do
        it 'returns an error without a reason' do
          xfer.update(provider: 'wire')
          expect(subject.resolve(id: xfer.id)).to eq OpenStruct.new(
               transfer: nil,
               errors: [
                 { path: %w[attributes reason], message: 'is not present' }
               ]
             )
        end

        it 'processes the wire successfully with a valid reason' do
          xfer.update(provider: 'wire')
          pr = Transfers::Processor.new(transfer: xfer)
          expect(pr).to receive(:process)
          expect(Transfers::Processor).to receive(:new).with(
            transfer: xfer
          ).and_return pr
          r = subject.resolve(id: xfer.id, wire_approval_reason: 'for frodo')
          expect(r).to eq OpenStruct.new(transfer: xfer.reload, errors: [])
          expect(r.transfer['approved_by_id']).to eq admin.id
        end
      end

      it 'raises a big fat error if its production' do
        expect(ENV).to receive(:fetch).with(
          'SERVER_ENV',
          'production'
        ).and_return 'production'
        expect(mutate).to eq OpenStruct.new(
             transfer: nil,
             errors: [
               {
                 path: %w[attributes id],
                 message: 'THIS IS NOT AVAILABLE IN PRODUCTION'
               }
             ]
           )
      end

      it 'returns an error response if the transfer cannot be found' do
        expect(subject.resolve(id: 123)).to eq OpenStruct.new(
             transfer: nil,
             errors: [
               { path: %w[attributes id], message: 'could not be found' }
             ]
           )
      end

      it 'returns an error response if the transfer is not processble' do
        xfer.update(status: 'sent')
        expect(mutate).to eq OpenStruct.new(
             transfer: nil,
             errors: [
               {
                 path: %w[attributes id],
                 message: 'Is not in a processable state.'
               }
             ]
           )
      end

      it 'logs an admin event' do
        allow_any_instance_of(Transfers::Processor).to receive(
          :process
        ).and_return true
        expect { mutate }.to change(AdminLog, :count).by(1)
      end

      it 'processes the transfer' do
        pr = Transfers::Processor.new(transfer: xfer)
        expect(pr).to receive(:process)
        expect(Transfers::Processor).to receive(:new).with(
          transfer: xfer
        ).and_return pr
        expect(mutate).to eq OpenStruct.new(transfer: xfer.reload, errors: [])
      end
    end
  end

  describe 'integration' do
    let(:query_string) { <<-GRAPHQL }
        mutation adminProcessTransfer($input: ProcessTransferInput!) {
          adminProcessTransfer(input: $input) {
            transfer {
              id
            }
            errors {
              path
              message
            }
          }
        }
      GRAPHQL

    context 'success' do
      let(:response) do
        mutation(
          query_string,
          variables: {
            input: {
              id: xfer.id
            }
          },
          context: {
            current_admin: admin
          }
        )
      end

      it 'should return the expected response' do
        allow_any_instance_of(Transfers::Processor).to receive(
          :process
        ).and_return true
        expect(response.data['adminProcessTransfer']['errors']).to eq []
        expect(
          response.data['adminProcessTransfer']['transfer']['id']
        ).to eq xfer.id.to_s
      end
    end
  end
end
