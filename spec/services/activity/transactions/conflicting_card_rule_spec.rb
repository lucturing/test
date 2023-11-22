require 'rails_helper'

RSpec.describe Activity::Transactions::ConflictingCardRule do
  let(:account) { create(:account) }
  let(:user) { account.users.first }
  let(:card) { create(:card, account: account, user: user, last_four: '9876') }
  let(:transaction) do
    create(
      :tran,
      account: account,
      amount_in_cents: 123,
      card: card,
      name: 'Bodos Bagels'
    )
  end
  let(:event) do
    ActivityEvent.new(
      user: user,
      event: 'conflicing_card_rule',
      meta: {
        id: transaction.id
      }
    )
  end
  let(:subject) { described_class.new(activity_event: event) }

  describe '#process' do
    it 'creates a push notification to the user' do
      creator =
        PushNotifications::Creator.new(
          user: user,
          title: '',
          body: '',
          event: ''
        )
      expect(creator).to receive(:create)
      expect(PushNotifications::Creator).to receive(:new).with(
        user: user,
        title: 'Action recommended',
        body:
          'Your Bodos Bagels transaction for card 9876 had conflicting rules. Your card rule was applied.',
        event: 'conflicting_card_rule',
        no_rollup: true,
        priority: 'high',
        meta: {
          'id' => transaction.id,
          :grouping => 'transaction',
          :team_id => account.team.id
        }
      ).and_return creator
      subject.process
    end
  end
end
