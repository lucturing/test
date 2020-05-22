require 'rails_helper'

RSpec.describe Transfers::NetworkHandler do
  describe '#new' do
    it 'expects an argument' do
      expect { described_class.new }.to raise_error ArgumentError
      expect {
        described_class.new(network_transfer: NetworkTransfer.new)
      }.to_not raise_error
    end
  end

  describe '#process' do
    it 'raises an error if the transfer type isnt implemented' do
      expect {
        described_class.new(network_transfer: NetworkTransfer.new).process
      }.to raise_error NotImplementedError
    end

    context 'goal transfers' do
      let(:user) { create(:user) }
      let(:source) { create(:goal, creator: user, user_ids: [user.id]) }
      let(:target) { create(:goal, creator: user, user_ids: [user.id]) }
      let(:xfer) do
        create(
          :network_transfer,
          source: source, target: target, initiator: user
        )
      end
      let(:subject) { described_class.new(network_transfer: xfer) }

      it 'calls the expected handler for goal transfers' do
        handler = Transfers::Handlers::GoalTransfer.new(network_transfer: xfer)
        expect(handler).to receive(:process)
        expect(Transfers::Handlers::GoalTransfer).to receive(:new).with(
          network_transfer: xfer
        ).and_return handler
        subject.process
      end
    end
  end
end
