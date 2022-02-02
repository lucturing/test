require 'rails_helper'

describe Mutations::Admin::EditAccountLockStatus do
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
        expect(subject.resolve(id: account.id, locked: true)).to eq OpenStruct
             .new(
             account: nil,
             errors: [
               { path: %w[attributes admin], message: 'must be logged in' }
             ]
           )
      end
    end

    context 'with an authenticated admin' do
      it 'requires an account id' do
        expect { subject.resolve }.to raise_error ArgumentError
        expect {
          subject.resolve(id: account.id, locked: true)
        }.to_not raise_error
      end

      it 'generates an activity event for lock status' do
        expect(ActivityEvent).to receive(:create).with(
          event: Activity::Users::AccountLocked::EVENT,
          user: account.users.first,
          meta: {
            id: account.id,
            lock_causing_object_id: nil,
            lock_causing_object_type: nil
          }
        )
        subject.resolve(
          id: account.id,
          locked: true,
          lock_type: 'soft',
          reason: 'spaghetti'
        )
      end
    end
  end
end
