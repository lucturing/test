require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::Admin::CreateInternalAdjustment do
  let!(:admin) { create(:admin) }
  let!(:account) { create(:account, last_available_balance: 100_00) }

  let!(:internal_account) { create(:internal_account) }
  let(:ctx) { { current_admin: admin } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

  let(:args) do
    { account_id: account.id, amount_in_cents: 3000, direction: 'debit' }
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
        expect(subject.resolve(**args)).to eq OpenStruct.new(
             internal_adjustment: nil,
             errors: [path: %w[attributes admin], message: 'must be signed in']
           )
      end
    end

    context 'with an authenticated admin' do
      before { allow_book_api }

      it 'requires args' do
        expect { subject.resolve }.to raise_error ArgumentError
        expect { subject.resolve(**args) }.to_not raise_error
      end

      it 'returns an error if the account cannot be found' do
        expect(
          subject.resolve(
            account_id: 1234,
            amount_in_cents: 3000,
            direction: 'credit'
          )
        ).to eq OpenStruct.new(
             internal_adjustment: nil,
             errors: [
               path: %w[attributes account],
               message: 'could not be found'
             ]
           )
      end

      it 'returns an error if a negative amount is received' do
        args.update(amount_in_cents: -3000)
        expect(subject.resolve(**args)).to eq OpenStruct.new(
             internal_adjustment: nil,
             errors: [
               path: %w[attributes amount],
               message: 'must be greater than 0'
             ]
           )
      end

      it 'returns an error if the account is closed' do
        account.update(closed_at: 1.days.ago)
        expect(subject.resolve(**args)).to eq OpenStruct.new(
             internal_adjustment: nil,
             errors: [
               path: %w[attributes account],
               message: 'not eligible for an adjustment'
             ]
           )
      end

      context 'internal account cannot be found' do
        let!(:internal_account) { {} }
        it 'returns an error' do
          expect(subject.resolve(**args)).to eq OpenStruct.new(
               internal_adjustment: nil,
               errors: [
                 path: %w[attributes internalAccount],
                 message: 'could not be found'
               ]
             )
        end
      end

      it 'returns an error both accounts dont have the same bank client' do
        account.update(bank_client: 'pokemon')
        expect(subject.resolve(**args)).to eq OpenStruct.new(
             internal_adjustment: nil,
             errors: [
               path: %w[attributes incompatible],
               message: 'bank clients'
             ]
           )
      end
    end
  end

  describe 'integration', :include_vault_client do
    let(:query_string) { <<-GRAPHQL }
    mutation adminCreateInternalAdjustment($input: CreateInternalAdjustmentInput!) {
      adminCreateInternalAdjustment(input: $input) {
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
            input: args
          },
          context: {
            current_admin: admin
          }
        )
      end

      it 'should return the expected response' do
        allow_book_api
        adj =
          response.data['adminCreateInternalAdjustment']['internalAdjustment']
        expect(
          response.data['adminCreateInternalAdjustment']['errors']
        ).to eq []
        expect(adj['amountInCents']).to eq args['amountInCents']
      end
    end
  end
end
