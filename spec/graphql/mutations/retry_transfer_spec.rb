require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::RetryTransfer, :include_vault_client do
  let(:user) { create(:user, :with_partner, :with_account) }
  let(:partner) { user.partners.first }
  let!(:account) do
    user.accounts.first.tap { |a| a.update(last_available_balance: 200_00) }
  end
  let(:ctx) { { current_user: user } }
  let(:params) { { id: transfer_id } }
  let(:transfer_id) { transfer.id }
  let(:transfer) do
    create :transfer,
           :paysomeone,
           :ach_credit,
           status: :canceled,
           creator: user,
           amount_in_cents: 1
  end
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

  describe '#resolve' do
    let!(:tp_account_balance) { 2000 }

    context 'without an authenticated user' do
      let(:ctx) { {} }

      it 'returns an error response' do
        expect(subject.resolve(**params)).to have_attributes(
          ok: false,
          errors: [{ path: %w[attributes user], message: 'must be signed in' }]
        )
      end
    end

    context 'with an authenticated user' do
      it 'returns the expected response if successful' do
        expect(subject.resolve(**params)).to have_attributes(
          ok: true,
          errors: []
        )
      end

      context 'if the transfer belongs to the users partner' do
        let(:transfer) do
          create :transfer,
                 :paysomeone,
                 :ach_credit,
                 account: account,
                 status: :canceled,
                 amount_in_cents: 1,
                 creator: partner
        end

        it 'returns the expected response if successful' do
          expect(subject.resolve(**params)).to have_attributes(
            ok: true,
            errors: []
          )
        end
      end

      context 'if the transfer does not belong to the user' do
        let(:transfer) do
          create :transfer,
                 :paysomeone,
                 :ach_credit,
                 account: account,
                 status: :canceled,
                 amount_in_cents: 1,
                 creator: create(:user)
        end

        it 'returns failure response' do
          expect(subject.resolve(**params)).to have_attributes(
            ok: false,
            errors: [
              {
                path: %w[attributes id],
                message: 'Transfer with that ID could not be found.'
              }
            ]
          )
        end
      end

      context 'if the transfer is not retryable by the user' do
        let(:transfer) do
          create :transfer,
                 :paysomeone,
                 :ach_credit,
                 account: account,
                 status: :posted,
                 amount_in_cents: 1,
                 creator: user
        end

        it 'returns failure response' do
          expect(subject.resolve(**params)).to have_attributes(
            ok: false,
            errors: [
              {
                path: %w[attributes id],
                message:
                  'Transfer could not be retried. Please create a new transfer instead.'
              }
            ]
          )
        end
      end
    end
  end

  describe 'integration' do
    let(:gql_string) { <<-GRAPHQL }
      mutation retryTransfer($input: RetryTransferInput!) {
        retryTransfer(input: $input) {
          ok
          errors {
            path
            message
          }
        }
      }
    GRAPHQL

    let(:response) do
      mutation(
        gql_string,
        variables: {
          input: {
            id: transfer.id
          }
        },
        context: ctx
      )
    end

    it 'should return the expected response' do
      expect(response.data['retryTransfer']).to match(
        'ok' => true,
        'errors' => []
      )
    end
  end
end
