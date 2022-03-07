require 'rails_helper'

describe Mutations::Admin::EditBankLock do
  let(:admin) { create(:admin) }
  let(:account) { create(:account) }
  let(:user) { account.users.first }
  let(:ctx) { { current_admin: admin } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

  before { account.users.last.destroy }

  describe '#resolve' do
    context 'without an authenticated admin' do
      let(:ctx) { {} }

      it 'returns an error response' do
        expect(
          subject.resolve(account_id: account.id, status: 'lock')
        ).to eq OpenStruct.new(
             account: nil,
             errors: [
               { path: %w[attributes admin], message: 'must be signed in' }
             ]
           )
      end
    end

    context 'with an authenticated admin' do
      context 'locking' do
        it 'returns an error if we try and lock without a non accepted reaosn' do
          expect(
            subject.resolve(
              account_id: account.id,
              status: 'lock',
              reason: 'spgaghetti'
            )
          ).to eq OpenStruct.new(
               account: nil,
               errors: [
                 {
                   path: %w[attributes reason],
                   message: 'is not an acceptable reason'
                 }
               ]
             )
        end
      end
    end
  end
end
