require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::Admin::Account do
  let(:admin) { create(:admin) }
  let(:account) { create(:account) }
  let(:ctx) { { current_admin: admin } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

  describe 'resolve' do
    context 'without an authenticated user' do
      it 'returns an empty collection' do
        expect(
          described_class
            .new(object: nil, context: {}, field: nil)
            .resolve(account_id: account.id)
        ).to eq ::Account.none
      end
    end

    context 'with an authenticated admin' do
      it 'returns an empty collection if the account cannot be found' do
        expect(::Accounts::Updater).to_not receive(:new)
        expect(subject.resolve(account_id: 1337)).to eq ::Account.none
      end

      it 'without an arg of force_refresh it returns the account and does not call the account updater SO' do
        expect(::Accounts::Updater).to_not receive(:new)
        expect(subject.resolve(account_id: account.id)).to eq account
      end

      it 'calls the account updater service' do
        updater = ::Accounts::Updater.new(account: account)
        expect(updater).to receive(:process)
        expect(::Accounts::Updater).to receive(:new).with(
          account: account,
          force_refresh: true
        ).and_return updater
        expect(
          subject.resolve(account_id: account.id, force_refresh: true)
        ).to eq account
      end
    end
  end
end
