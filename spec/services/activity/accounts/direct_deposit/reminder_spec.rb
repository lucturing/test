require 'rails_helper'
require 'support/shared_examples/an_activity'

RSpec.describe Activity::Accounts::DirectDeposit::Reminder do
  let!(:user) { create(:user, first_name: 'Brian') }

  let!(:partner) { create(:user, first_name: 'Dave') }

  let!(:account) do
    create(
      :account,
      created_at: 3.days.ago,
      first_direct_deposit_at: nil,
      team: create(:team, name: 'borksters'),
      owners: [user, partner],
      account_type: 'joint'
    )
  end
  let!(:rel) { Relationship.create_couple(user: user, partner: partner) }

  let(:event) do
    ActivityEvent.new(user: user, event: 'direct_deposit_reminder', meta: {})
  end
  let(:subject) { described_class.new(activity_event: event) }

  describe '#process' do
    before do
      allow(user).to receive(:push_tokens).and_return(['1234'])

      event.update(meta: { account_id: account.id, push_part: 'pt_1' })
    end

    it_behaves_like 'an activity that creates an alert' do
      let(:title) { 'Get VIP status and earn 2.43% APY on your account' }
      let(:body) do
        'You can get upgraded to VIP for free when you have qualifying direct deposits to your Zeta account.'
      end
      let(:meta) { event.meta.merge(grouping: 'direct_deposit') }
      let(:team) { account.team }
    end

    it_behaves_like 'an activity that creates a push notification' do
      let(:title) { 'Get VIP status and earn 2.43% APY on your account' }
      let(:body) do
        'You can get upgraded to VIP for free when you have qualifying direct deposits to your Zeta account.'
      end
      let(:meta) do
        event.meta.merge(
          grouping: 'direct_deposit',
          alert_id: alert.id,
          team_id: account.team.id
        )
      end
    end

    context 'pt_2' do
      before do
        event.update(meta: { account_id: account.id, push_part: 'pt_2' })
      end

      it 'has the correct title' do
        expect(subject.title).to eq '💡 Zeta Insider Tip:'
      end

      it 'has the correct body' do
        expect(
          subject.body
        ).to eq 'Link direct deposit to Zeta so your card is always ready to go'
      end
    end

    context 'pt_3' do
      before do
        event.update(meta: { account_id: account.id, push_part: 'pt_3' })
      end

      it 'has the correct title' do
        expect(subject.title).to eq 'Put your Zeta account on auto-pilot 💸'
      end

      it 'has the correct body' do
        expect(
          subject.body
        ).to eq 'Link direct deposit so you can automate your money.'
      end
    end

    context 'pt_4' do
      before do
        event.update(meta: { account_id: account.id, push_part: 'pt_4' })
      end

      it 'has the correct title' do
        expect(subject.title).to eq 'We wanna make you a VIP'
      end

      it 'has the correct body' do
        expect(
          subject.body
        ).to eq "Make qualifying direct deposits or keep an average daily balance of $5,000.00 in your Zeta account and we'll make you a VIP that earns 2.43% APY & more"
      end
    end

    context 'pt_5' do
      before do
        event.update(meta: { account_id: account.id, push_part: 'pt_5' })
      end

      it 'has the correct title' do
        expect(subject.title).to eq 'Unlock 2.43% APY & other perks for free'
      end

      it 'has the correct body' do
        expect(
          subject.body
        ).to eq 'Make qualifying direct deposits or keep an average daily balance of $5,000.00 in your Zeta account and become a VIP'
      end
    end
  end

  describe '#process_async' do
    it 'calls process' do
      expect(subject).to receive(:process)
      subject.process_async
    end
  end
end
