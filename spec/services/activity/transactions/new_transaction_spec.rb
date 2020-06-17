require 'rails_helper'

RSpec.describe Activity::Transactions::NewTransaction do
  let(:account) { create(:account) }
  let(:user) { account.users.first }
  let(:partner) { account.users.last }
  let!(:relationship) do
    Relationship.create_couple(user: user, partner: partner)
  end
  let(:transaction) do
    create(:tran, account: account, amount_in_cents: 123, name: 'Bojangles')
  end
  let(:event) do
    ActivityEvent.new(
      user: user,
      event: 'new_transaction',
      meta: { id: transaction.id, owner: 'me' }
    )
  end
  let(:subject) { described_class.new(activity_event: event) }

  before do
    user.update(pfm_user: create(:pfm_user, first_name: 'Sam'))
    partner.update(pfm_user: create(:pfm_user, first_name: 'Daniel'))
  end

  describe 'contants' do
    it 'has the correct value for EVENT' do
      expect(
        Activity::Transactions::NewTransaction::EVENT
      ).to eq 'new_transaction'
    end
  end

  describe '#process' do
    it 'creates a push notification to the user' do
      creator =
        PushNotifications::Creator.new(
          user: user, title: '', body: '', event: ''
        )
      expect(creator).to receive(:create)
      expect(PushNotifications::Creator).to receive(:new).with(
        user: user,
        title: 'Your Zeta Card made a purchase for $1.23 at Bojangles',
        body: '',
        event: Activity::Transactions::NewTransaction::EVENT,
        meta: {
          'id' => transaction.id, 'owner' => 'me', grouping: 'transaction'
        }
      ).and_return creator
      subject.process
    end
  end

  describe '#process_async' do
    it 'calls process' do
      expect(subject).to receive(:process)
      subject.process_async
    end
  end

  describe '#title' do
    it 'returns the correct title for my transaction' do
      expect(
        subject.title
      ).to eq 'Your Zeta Card made a purchase for $1.23 at Bojangles'
    end

    it 'returns the correct title for my partners transaction' do
      event.update(meta: event.meta.merge('owner' => 'partner'))
      expect(
        subject.title
      ).to eq "Daniel's Zeta Card made a purchase for $1.23 at Bojangles"
    end
  end
end
