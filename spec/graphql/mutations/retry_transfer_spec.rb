require 'rails_helper'

describe Mutations::RetryTransfer, :include_vault_client do
  let(:user) { create(:user, :with_account) }
  let(:account) { user.accounts.first }
  let(:ctx) { { current_user: user } }
  let(:params) { { id: transfer_id } }
  let(:transfer_id) { transfer.id }
  let(:transfer) do
    create :transfer, :paysomeone, :ach_credit, status: :canceled, creator: user
  end
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

  describe '#resolve' do
    context 'without an authenticated user' do
      let(:ctx) { {} }

      it 'returns an error response' do
        expect(subject.resolve(params)).to eq OpenStruct.new(
             ok: false,
             errors: [
               { path: %w[attributes user], message: 'must be signed in' }
             ]
           )
      end
    end

    context 'with an authenticated user' do
      it 'returns the expected response if successful' do
        expect(subject.resolve(params)).to have_attributes(ok: true, errors: [])
      end

      context 'if the transfer does not belong to the user' do
        let(:transfer) do
          create :transfer,
                 :paysomeone,
                 :ach_credit,
                 account: account,
                 status: :canceled,
                 creator: create(:user)
        end

        it 'returns failure response' do
          expect(subject.resolve(params)).to have_attributes(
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
                 creator: user
        end

        it 'returns failure response' do
          expect(subject.resolve(params)).to have_attributes(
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
end
