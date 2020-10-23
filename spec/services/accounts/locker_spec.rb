require 'rails_helper'

RSpec.describe Accounts::Locker do
  let!(:system_account) { create(:system_account_admin) }
  let!(:account) { create(:account) }
  let(:user) { account.users.first }
  let(:subject) { described_class.new(account: account) }

  before { account.users.last.destroy }

  describe '#new' do
    it 'requires an account argument' do
      expect { described_class.new }.to raise_error ArgumentError
      expect { subject }.to_not raise_error
    end
  end

  describe '#lock' do
    it 'generates an activity event for lock status' do
      expect(ActivityEvent).to receive(:create).with(
        event: Activity::Users::AccountLocked::EVENT,
        user: user,
        meta: { id: account.id }
      ).and_call_original
      expect { subject.lock }.to change(ActivityEvent, :count).by(1)
    end
  end

  describe '#unlock' do
    it 'generates an activity event for lock status' do
      expect(ActivityEvent).to receive(:create).with(
        event: Activity::Users::AccountUnlocked::EVENT,
        user: user,
        meta: { id: account.id }
      ).and_call_original
      expect { subject.unlock }.to change(ActivityEvent, :count).by(1)
    end
  end
end
