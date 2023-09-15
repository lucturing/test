require 'rails_helper'
require 'support/shared_examples/an_activity'

RSpec.describe Activity::Transactions::InterestPayout do
  let(:account) { create(:account) }
  let(:user) { account.users.first }
  let(:ia) do
    build(:internal_adjustment, code: 'interest_disbursement', subcode: 'vip')
  end
  let(:transaction) do
    create(
      :tran,
      account: account,
      amount_in_cents: 123,
      name: 'Zeta VIP Interest Payment',
      interest: true
    )
  end
  let(:event) do
    ActivityEvent.new(
      user: user,
      event: 'interest_payout',
      meta: {
        id: transaction.id
      }
    )
  end
  let(:subject) { described_class.new(activity_event: event) }

  before { allow(subject).to receive(:ia).at_least(1).times.and_return ia }

  describe '#process' do
    it_behaves_like 'an activity that creates an alert' do
      let(:title) { subject.title }
      let(:body) { subject.body }
      let(:source) { transaction }
      let(:meta) { event.meta.merge(grouping: 'transaction') }
      let(:team) { account.team }
    end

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
        event: 'new_transaction',
        no_rollup: true,
        priority: 'high',
        meta: {
          'id' => transaction.id,
          :grouping => 'transaction',
          :team_id => account.team.id,
          :alert_id => a_kind_of(Integer)
        }
      ).and_return creator
      subject.process
    end
  end

  describe '#title' do
    it 'returns the correct title for VIP' do
      expect(subject.title).to eq 'Zeta VIP Savings Boost 🚀'
    end

    it 'returns the correct title for non vip' do
      ia.subcode = nil
      expect(subject.title).to eq "Team #{account.team.name} Zeta Boost"
    end
  end

  describe '#body' do
    context 'for vip' do
      context 'for joint account' do
        it 'returns the correct body' do
          account.monthly_account_snapshots.create(
            month: 1.month.ago.month,
            year: 1.month.ago.year,
            interest_rate: 0.00123
          )
          expect(
            subject.body
          ).to eq "Woohoo! Your status earned you 0.12% APY interest last month on Team #{account.team.name}'s account.\n+ $1.23"
        end
      end

      context 'for individual account' do
        before { account.update(account_type: 'individual') }

        it 'returns the correct body' do
          account.monthly_account_snapshots.create(
            month: 1.month.ago.month,
            year: 1.month.ago.year,
            interest_rate: 0.00123
          )
          expect(
            subject.body
          ).to eq "Woohoo! Your status earned you 0.12% APY interest last month to your personal account.\n+ $1.23"
        end
      end
    end

    context 'for non-vip' do
      before { ia.subcode = nil }

      context 'for joint account' do
        it 'returns the correct body' do
          expect(subject.body).to eq "+ $1.23\n#{Date.today.strftime('%b %d')}"
        end
      end

      context 'for individual account' do
        before { account.update(account_type: 'individual') }
        it 'returns the correct body' do
          expect(subject.body).to eq "+ $1.23\n#{Date.today.strftime('%b %d')}"
        end
      end
    end
  end
end
