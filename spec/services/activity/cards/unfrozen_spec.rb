require 'rails_helper'

RSpec.describe Activity::Cards::Unfrozen do
  let(:account) { create(:account) }
  let!(:user) { account.users.first }
  let(:card) { create(:card, account: account) }
  let(:event) do
    ActivityEvent.new(user: user, event: 'card_unfrozen', meta: { id: card.id })
  end
  let(:subject) { described_class.new(activity_event: event) }

  describe '#process' do
  end

  describe '#process_async' do
    it 'calls process' do
      expect(subject).to receive(:process)
      subject.process_async
    end
  end
end
