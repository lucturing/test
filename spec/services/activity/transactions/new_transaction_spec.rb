require 'rails_helper'

RSpec.describe Activity::Transactions::NewTransaction do
  let!(:team) do
    account.team.tap do |t|
      t.update(name: 'booyah')
      t.team_memberships.update_all(push_new_charges: true)
    end
  end
  let(:account) { create(:account, name: 't34m') }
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
    user.update(first_name: 'Sam')
    partner.update(first_name: 'Daniel')
  end

  describe 'constants' do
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
      expect(subject.title).to eq transaction.name
    end
  end

  describe '#body' do
    it 'returns the correct body for a debit' do
      expect(subject.body).to eq <<~EOF.chomp
        - $1.23
      EOF
    end

    it 'returns the correct body for a credit' do
      transaction.update(amount_in_cents: 123)
      expect(subject.body).to eq <<~EOF.chomp
        + $1.23
      EOF
    end

    it 'returns the correct body if the user has multiple teams' do
      team2 = create(:team)
      team2.team_memberships.create(user: user)
      user.reload
      expect(subject.body).to eq <<~EOF.chomp
        - $1.23
        (Team booyah)
      EOF
    end

    it 'returns the correct body if the user has multiple teams and this account is individual' do
      team2 = create(:team)
      team2.team_memberships.create(user: user)
      account.update(account_type: 'individual')
      user.reload
      expect(subject.body).to eq <<~EOF.chomp
        - $1.23
        (Personal account)
      EOF
    end

    context 'for a refund' do
      let(:transaction) do
        create(
          :tran,
          :posted_card,
          account: account,
          amount_in_cents: 100,
          refund: true,
          owner: user
        )
      end
      let(:card) { transaction.card }

      it 'returns the correct body' do
        expect(subject.body).to eq <<~EOF.chomp
          #{card.user.first_name} got refunded $1.00 to Team booyah
        EOF
      end

      context 'for a personal account' do
        let(:account) { create(:account, :individual) }
        let!(:team) do
          account.team.tap do |t|
            t.team_memberships.update_all(push_new_charges: true)
          end
        end

        it 'returns the correct body' do
          expect(subject.body).to eq <<~EOF.chomp
            You got refunded $1.00 to your personal account
          EOF
        end
      end
    end

    context 'for a push to card' do
      let(:transaction) do
        create(
          :tran,
          :push_to_card,
          account: account,
          amount_in_cents: 100,
          owner: user
        )
      end
      let(:card) { transaction.card }

      it 'returns the correct body' do
        expect(subject.body).to eq <<~EOF.chomp
          #{card.user.first_name} deposited $1.00 to Team booyah
        EOF
      end

      context 'for a personal account' do
        let(:account) { create(:account, :individual) }
        let!(:team) do
          account.team.tap do |t|
            t.team_memberships.update_all(push_new_charges: true)
          end
        end

        it 'returns the correct body' do
          expect(subject.body).to eq <<~EOF.chomp
            You deposited $1.00 to your personal account
          EOF
        end
      end
    end

    context 'for a charge card transaction' do
      let(:transaction) do
        create(
          :tran,
          :posted_card,
          account: account,
          amount_in_cents: -100,
          owner: user
        )
      end
      let(:card) { transaction.card }

      it 'returns the correct body' do
        expect(subject.body).to eq <<~EOF.chomp
          #{card.user.first_name} spent $1.00 from Team booyah
        EOF
      end

      context 'for a personal account' do
        let(:account) { create(:account, :individual) }
        let!(:team) do
          account.team.tap do |t|
            t.team_memberships.update_all(push_new_charges: true)
          end
        end

        it 'returns the correct body' do
          expect(subject.body).to eq <<~EOF.chomp
            You spent $1.00 from your personal account
          EOF
        end
      end
    end
  end
end
