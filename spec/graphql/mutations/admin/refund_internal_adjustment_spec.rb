require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::Admin::RefundInternalAdjustment do
  let!(:admin) { create(:admin) }
  let!(:account) { create(:account) }

  let!(:internal_account) { create(:internal_account) }
  let(:ctx) { { current_admin: admin } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

  let!(:adj) do
    create(
      :internal_adjustment,
      from: internal_account,
      to: account,
      amount_in_cents: 3000,
      creator: Admin.system_account,
      processing_completed_at: 1.days.ago
    )
  end

  let(:allow_book_api) do
    allow(vault_client.book_api).to receive(:create).and_return(
      Vault::Responses::Generic.new(
        OpenStruct.new(
          status: 200,
          body: { id: 'good_treasury_id', status: 'pending' }.to_json
        )
      )
    )
  end

  describe '#resolve', :include_vault_client do
    context 'without an authenticated admin' do
      it 'returns an error' do
        ctx.update(current_admin: nil)
        expect(
          subject.resolve(internal_adjustment_id: adj.id, reason: 'spaghetti')
        ).to eq OpenStruct.new(
             internal_adjustment: nil,
             errors: [path: %w[attributes admin], message: 'must be signed in']
           )
      end
    end

    context 'with an authenticated admin' do
      it 'requires args' do
        expect { subject.resolve }.to raise_error ArgumentError
        expect {
          subject.resolve(internal_adjustment_id: adj.id, reason: 'spaghetti')
        }.to_not raise_error
      end

      it 'returns an error if the ia does not exist' do
        expect(
          subject.resolve(internal_adjustment_id: 1234, reason: 'spaghetti')
        ).to eq OpenStruct.new(
             internal_adjustment: nil,
             errors: [path: %w[attributes ia], message: 'could not be found']
           )
      end

      it 'returns an error if the ia hasnt finished processing yet' do
        adj.update(processing_completed_at: nil)
        expect(
          subject.resolve(internal_adjustment_id: adj.id, reason: 'spaghetti')
        ).to eq OpenStruct.new(
             internal_adjustment: nil,
             errors: [
               path: %w[attributes currentAdjustment],
               message: 'has not completed processing'
             ]
           )
      end
    end
  end

  describe 'integration', :include_vault_client do
    let(:query_string) { <<-GRAPHQL }
    mutation adminRefundInternalAdjustment($input: RefundInternalAdjustmentInput!) {
      adminRefundInternalAdjustment(input: $input) {
        internalAdjustment {
          amountInCents
        }
        errors {
          path
          message
        }
      }
    }
  GRAPHQL

    context 'internalAdjustment type' do
      let(:response) do
        mutation(
          query_string,
          variables: {
            input: {
              internal_adjustment_id: adj.id,
              reason: 'spaghetti'
            }
          },
          context: {
            current_admin: admin
          }
        )
      end

      it 'should return the expected response' do
        expect_any_instance_of(InternalAdjustment).to receive(
          :process
        ).and_return true
        allow_book_api
        refunded_adj =
          response.data['adminRefundInternalAdjustment']['internalAdjustment']
        expect(
          response.data['adminRefundInternalAdjustment']['errors']
        ).to eq []
        expect(refunded_adj['amountInCents']).to eq adj.amount_in_cents
      end
    end
  end
end
