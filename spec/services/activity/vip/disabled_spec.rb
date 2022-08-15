require 'rails_helper'

RSpec.describe Activity::Vip::Disabled do
  let!(:account) { create(:account, :with_team) }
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
      event: 'vip_disabled',
      meta: {
        account_id: account.id,
        team_id: account.team.id
      }
    )
  end
  let(:subject) { described_class.new(activity_event: event) }

  describe 'contants' do
    it 'has the correct value for EVENT' do
      expect(Activity::Vip::Disabled::EVENT).to eq 'vip_disabled'
    end
  end

  describe '#process' do
    context 'joint account' do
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
          title: 'Status Alert ⚠️',
          body:
            "Unfortunately Team #{account.team.name} no longer has VIP benefits. To regain access - resume qualifying direct deposits to your account.",
          event: 'vip_disabled',
          no_rollup: true,
          priority: 'high',
          meta: {
            'account_id' => account.id,
            'team_id' => account.team.id,
            :grouping => 'direct_deposit'
          }
        ).and_return creator
        subject.process
      end
    end
  end

  context 'individual account' do
    before { account.update(account_type: 'individual') }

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
        title: 'Status Alert ⚠️',
        body:
          'Unfortunately you no longer have VIP benefits on your personal account. To regain access - resume qualifying direct deposits to your account.',
        event: 'vip_disabled',
        no_rollup: true,
        priority: 'high',
        meta: {
          'account_id' => account.id,
          'team_id' => account.team.id,
          :grouping => 'direct_deposit'
        }
      ).and_return creator
      subject.process
    end
  end
end
