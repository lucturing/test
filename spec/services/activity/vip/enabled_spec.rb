require 'rails_helper'
require 'support/shared_examples/an_activity'

RSpec.describe Activity::Vip::Enabled do
  let!(:account) { create(:account) }
  let!(:tx) do
    create(
      :tran,
      account: account,
      direct_deposit: true,
      amount_in_cents: 1200_00
    )
  end
  let(:user) { account.users.first }
  let(:event) do
    ActivityEvent.new(
      user: user,
      event: 'vip_enabled',
      meta: {
        tran_id: tx.id,
        account_id: account.id,
        team_id: account.team.id
      }
    )
  end

  let(:subject) { described_class.new(activity_event: event) }

  describe 'contants' do
    it 'has the correct value for EVENT' do
      expect(Activity::Vip::Enabled::EVENT).to eq 'vip_enabled'
    end
  end

  describe '#process' do
    it 'sends an email' do
      mailer = AccountMailer.vip_enabled(user: user, account: account)
      expect(mailer).to receive(:deliver)
      expect(AccountMailer).to receive(:vip_enabled).with(
        user: user,
        account: account
      ).and_return mailer
      subject.process
    end

    context 'joint account' do
      it_behaves_like 'an activity that creates an alert' do
        let(:title) { subject.title }
        let(:body) do
          "Your Zeta VIP status comes with #{Account.current_vip_apy}% APY to help you get to your goals quicker. Enjoy 😁 💰."
        end
        let(:source) { tx }
        let(:meta) { event.meta.merge(grouping: 'transaction') }
        let(:expires_at) { 2.weeks.from_now }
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
          title:
            "Congratulations! Team #{account.team.name} has been upgraded.",
          body:
            "Your Zeta VIP status comes with #{Account.current_vip_apy}% APY to help you get to your goals quicker. Enjoy 😁 💰.",
          event: 'vip_enabled',
          no_rollup: true,
          priority: 'high',
          meta:
            event.meta.merge(
              grouping: 'transaction',
              alert_id: a_kind_of(Integer),
              team_id: account.team.id
            )
        ).and_return creator
        subject.process
      end
    end
  end

  context 'individual account' do
    before { account.update(account_type: 'individual') }

    it_behaves_like 'an activity that creates an alert' do
      let(:title) { subject.title }
      let(:body) do
        "Your Zeta VIP status comes with #{Account.current_vip_apy}% APY to help you get to your goals quicker. Enjoy 😁 💰."
      end
      let(:source) { tx }
      let(:meta) { event.meta.merge(grouping: 'transaction') }
      let(:expires_at) { 2.weeks.from_now }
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
        title: 'Congratulations! Your personal account has been upgraded.',
        body:
          "Your Zeta VIP status comes with #{Account.current_vip_apy}% APY to help you get to your goals quicker. Enjoy 😁 💰.",
        event: 'vip_enabled',
        no_rollup: true,
        priority: 'high',
        meta:
          event.meta.merge(
            grouping: 'transaction',
            alert_id: a_kind_of(Integer),
            team_id: account.team.id
          )
      ).and_return creator

      subject.process
    end
  end
end
