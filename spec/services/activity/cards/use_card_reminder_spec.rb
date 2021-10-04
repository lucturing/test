require 'rails_helper'
require 'support/shared_examples/an_activity'

RSpec.describe Activity::Cards::UseCardReminder do
  let(:user_team) { create(:team) }
  let(:account) { create(:account, :miser) }
  let!(:team_account) do
    create(:account_team, account: account, team: user_team)
  end
  let!(:user) { account.users.first }
  let(:card) { create(:card, account: account) }
  let(:event) do
    ActivityEvent.new(
      user: user,
      event: 'card_activated',
      meta: {
        id: card.id
      }
    )
  end
  let(:subject) { described_class.new(activity_event: event) }

  describe 'contants' do
    it 'has the correct value for EVENT' do
      expect(Activity::Cards::UseCardReminder::EVENT).to eq 'use_card_reminder'
    end
  end

  describe '#process' do
    context 'miser' do
      it_behaves_like 'an activity that creates an alert' do
        let(:title) { 'Give your Zeta card some love 💚' }
        let(:body) do
          'Using your Zeta 💳 is an easy way to simplify your joint expenses'
        end
        let(:meta) { event.meta.merge(grouping: 'overview') }
        let(:team) { user_team }
      end

      it_behaves_like 'an activity that creates a push notification' do
        let(:title) { 'Give your Zeta card some love 💚' }
        let(:body) do
          'Using your Zeta 💳 is an easy way to simplify your joint expenses'
        end
        let(:meta) do
          event.meta.merge(
            alert_id: alert.id,
            grouping: 'overview',
            team_id: user_team.id
          )
        end
      end

      it 'sends them the reminder to use card email' do
        mail_obj = CardMailer.use_card_reminder(user: user)
        expect(mail_obj).to receive(:deliver)
        expect(CardMailer).to receive(:use_card_reminder).with(
          user: user
        ).and_return mail_obj
        subject.process
      end
    end

    context 'fbo account' do
      let!(:account) { create(:account, :fbo) }

      it 'sends the fbo specific mailer' do
        mailer = FboOptInMailer.card_activation_reminder(user: user)
        expect(mailer).to receive(:deliver)
        expect(FboOptInMailer).to receive(:card_activation_reminder).with(
          user: user
        ).and_return mailer
        subject.process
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
