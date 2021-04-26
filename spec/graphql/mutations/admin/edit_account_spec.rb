require 'rails_helper'

describe Mutations::Admin::AdminEditAccount do
  let(:admin) { create(:admin) }
  let(:account) { create(:account) }
  let(:user) { account.users.first }
  let(:ctx) { { current_admin: admin } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

  describe '#resolve' do
    context 'without an authenticated admin' do
      let(:ctx) { {} }

      it 'returns an error response' do
        expect(subject.resolve(id: account.id)).to eq OpenStruct.new(
             account: Account.none,
             errors: [
               { path: %w[attributes admin], message: 'must be logged in' }
             ]
           )
      end
    end

    context 'with an authenticated admin arguments' do
      closure_reason = 'Old Android'
      it 'returns an error response if the account cannot be found' do
        expect(subject.resolve(id: nil)).to eq OpenStruct.new(
             account: Account.none,
             errors: [
               { path: %w[attributes id], message: 'could not be found' }
             ]
           )
      end

      it 'with valid args updates closure reason on the account' do
        response =
          subject.resolve(id: account.id, closure_reason: closure_reason)
        expect(response.account.closure_reason).to eq closure_reason
      end

      it 'does not update with nil values' do
        account.update(closure_reason: closure_reason)
        response = subject.resolve(id: account.id, closure_reason: nil)
        expect(response.account).to eq account
      end
    end
  end
end
