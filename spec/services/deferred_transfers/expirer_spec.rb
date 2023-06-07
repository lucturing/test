require 'rails_helper'

RSpec.describe DeferredTransfers::Expirer do
  let(:from) { create(:account) }
  let(:user) { from.users.first }

  let(:obj) do
    create(:deferred_transfer, creator: user, from: from, trigger_object: user)
  end
  subject { described_class.new(deferred_transfer: obj) }

  describe '#process' do
    it 'does nothing if the object has been processed' do
      obj.update(processed_at: Time.current)
      expect { subject.process }.to_not change(obj, :expired_at)
    end

    it 'does nothing if the object has been expired' do
      obj.update(expired_at: Time.current)
      expect { subject.process }.to_not change(obj, :expired_at)
    end

    it 'does nothing if the object is not pending' do
      obj.update(status: 'canceled')
      expect { subject.process }.to_not change(obj, :expired_at)
    end

    it 'sets the expired at timestamp and updates the status when expired' do
      subject.process
      expect(obj.expired_at).to be_present
      expect(obj.status).to eq 'expired'
    end
  end
end
