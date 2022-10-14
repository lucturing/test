require 'rails_helper'

RSpec.describe Activity::Transactions::NewTransaction do
  let(:account) { create(:account, team: create(:team), name: 't34m') }
  let(:user) { account.users.first }
  let(:partner) { account.users.last }
  let!(:relationship) do
    Relationship.create_couple(user: user, partner: partner)
  end
  let(:transaction) do
    create(:tran, account: account, amount_in_cents: -123, name: 'Bojangles')
  end
  let(:category) { transaction.category }
  let(:event) do
    ActivityEvent.new(
      user: user,
      event: 'new_transaction',
      meta: {
        id: transaction.id,
        account_id: account.id,
        owner: 'me'
      }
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
        event: Activity::Transactions::NewTransaction::EVENT,
        no_rollup: true,
        priority: 'high',
        deliver_now: true,
        meta: {
          'id' => transaction.id,
          'account_id' => account.id,
          'owner' => 'me',
          :grouping => 'transaction',
          :team_id => account.team.id
        }
      ).and_return creator
      subject.process
    end

    # it 'triggers the category tracking tracker' do
    #   tr =
    #     CategoryTrackings::Tracker.new(
    #       user: user,
    #       category: category,
    #       account: account
    #     )
    #   expect(tr).to receive(:process)
    #   expect(CategoryTrackings::Tracker).to receive(:new).with(
    #     user: user,
    #     category: category,
    #     account: account
    #   ).and_return tr
    #   subject.process
    # end
  end

  describe '#process_async' do
    it 'enqueues the job' do
      Timecop.freeze do
        wait_until = 10.seconds.from_now
        doer = Activity::AsyncProcessJob.set(wait_until: wait_until)
        expect(doer).to receive(:perform_later).with(
          activity_event_id: event.id
        )
        expect(Activity::AsyncProcessJob).to receive(:set).with(
          wait_until: wait_until
        ).and_return doer
        subject.process_async
      end
    end
  end

  describe '#title' do
    it 'returns the correct title' do
      expect(subject.title).to eq "Team #{account.team.name} transaction"
    end

    context 'with an individual account' do
      before { account.update(account_type: 'individual') }
      it 'returns the correct title' do
        expect(subject.title).to eq 'New transaction'
      end
    end
  end

  describe '#body' do
    it 'returns the correct body for a debit' do
      expect(subject.body).to eq <<~EOF.chomp
        Bojangles
        - $1.23
        #{Date.today.strftime('%b %d')}
      EOF
    end

    it 'returns the correct body for a credit' do
      transaction.update(amount_in_cents: 123)
      expect(subject.body).to eq <<~EOF.chomp
        Bojangles
        + $1.23
        #{Date.today.strftime('%b %d')}
      EOF
    end
  end
end
