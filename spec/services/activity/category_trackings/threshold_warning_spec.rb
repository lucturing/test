require 'rails_helper'

RSpec.describe Activity::CategoryTrackings::ThresholdWarning do
  let(:account) { create(:account, team: create(:team)) }
  let(:user) { account.users.first }
  let(:partner) { account.users.last }
  let!(:relationship) do
    Relationship.create_couple(user: user, partner: partner)
  end
  let(:transaction) do
    create(
      :tran,
      account: account,
      amount_in_cents: -123,
      name: 'Bojangles',
      occurred_at: Date.parse('2020-09-23')
    )
  end

  let(:category) { transaction.category }
  let(:category_tracking) do
    create(
      :category_tracking,
      category: category,
      scope: 'week',
      amount_in_cents: 200,
      creator: user,
      last_editor: user
    )
  end
  let(:event) do
    ActivityEvent.new(
      user: user,
      event: 'category_tracking_warning',
      meta: {
        id: category_tracking.id,
        perc: 82,
        amount_in_cents: transaction.amount_in_cents,
        account_id: account.id
      }
    )
  end
  let(:subject) { described_class.new(activity_event: event) }

  describe 'contants' do
    it 'has the correct value for EVENT' do
      expect(
        Activity::CategoryTrackings::ThresholdWarning::EVENT
      ).to eq 'category_tracking_warning'
    end
  end

  describe '#process' do
    it 'doesnt generate a push notif if the user has new charges off' do
      user.update(push_new_charges: false)
      expect(PushNotifications::Creator).to_not receive(:new)
      subject.process
    end

    it 'creates a push notification to the user if enabled' do
      user.update(push_new_charges: true)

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
        title: subject.title,
        body: subject.body,
        event: Activity::CategoryTrackings::ThresholdWarning::EVENT,
        no_rollup: true,
        meta: {
          'perc' => 82,
          'amount_in_cents' => transaction.amount_in_cents,
          'account_id' => account.id,
          :search => category.hashtag,
          :grouping => 'transaction',
          :alert_id => a_kind_of(Integer),
          :team_id => account.team.id
        }
      ).and_return creator
      subject.process
    end

    it 'creates an alert for the user' do
      subject.process
      alert = user.alerts.last
      expect(alert.title).to eq subject.title
      expect(alert.subtitle).to eq subject.body
      expect(
        alert.event
      ).to eq Activity::CategoryTrackings::ThresholdWarning::EVENT
      expect(alert.meta).to eq(
        {
          'id' => category_tracking.id,
          'perc' => 82,
          'amount_in_cents' => transaction.amount_in_cents,
          'grouping' => 'overview',
          'account_id' => account.id
        }
      )
      expect(alert.expires_at).to_not eq nil
    end
  end

  describe '#process_async' do
    it 'calls process' do
      expect(subject).to receive(:process)
      subject.process_async
    end
  end

  describe '#title' do
    it 'returns the correct title' do
      category.update(hashtag: '#Bojangles')
      expect(subject.title).to eq 'Your #Bojangles tracker is at 82%'
    end
  end

  describe '#body' do
    it 'returns the correct body' do
      category.update(hashtag: '#Bojangles')
      expect(
        subject.body
      ).to eq "You've spent - $1.23 out of your $2.00 #Bojangles limit. Tap here for more info."
    end
  end
end
