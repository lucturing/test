require 'rails_helper'
require 'support/shared_examples/an_activity'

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
      it_behaves_like 'an activity that creates an alert' do
        let(:title) { 'Status Alert ⚠️' }
        let(:body) { subject.body }
        let(:meta) { event.meta.merge(grouping: 'direct_deposit') }
        let(:team) { account.team }
        let(:expires_at) { 2.weeks.from_now }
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
          title: 'Status Alert ⚠️',
          body: subject.body,
          event: 'vip_disabled',
          no_rollup: true,
          priority: 'high',
          meta: {
            'account_id' => account.id,
            'team_id' => account.team.id,
            :grouping => 'direct_deposit',
            :alert_id => a_kind_of(Integer)
          }
        ).and_return creator
        subject.process
      end
    end
  end

  context 'individual account' do
    before { account.update(account_type: 'individual') }

    it_behaves_like 'an activity that creates an alert' do
      let(:title) { 'Status Alert ⚠️' }
      let(:body) { subject.body }
      let(:meta) { event.meta.merge(grouping: 'direct_deposit') }
      let(:team) { account.team }
      let(:expires_at) { 2.weeks.from_now }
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
        title: 'Status Alert ⚠️',
        body: subject.body,
        event: 'vip_disabled',
        no_rollup: true,
        priority: 'high',
        meta: {
          'account_id' => account.id,
          'team_id' => account.team.id,
          :grouping => 'direct_deposit',
          :alert_id => a_kind_of(Integer)
        }
      ).and_return creator
      subject.process
    end
  end
end
