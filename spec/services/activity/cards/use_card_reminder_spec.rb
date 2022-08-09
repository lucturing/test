require 'rails_helper'
require 'support/shared_examples/an_activity'

RSpec.describe Activity::Cards::UseCardReminder do
  let(:user_team) { create(:team) }
  let(:account) { create(:account) }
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
    it_behaves_like 'an activity that creates an alert' do
      let(:title) { 'Give your Zeta card some love 💚' }
      let(:body) do
        'Using your Zeta 💳 is an easy way to simplify your shared expenses.'
      end
      let(:meta) { event.meta.merge(grouping: 'overview') }
      let(:team) { user_team }
    end

    it_behaves_like 'an activity that creates a push notification' do
      let(:title) { 'Give your Zeta card some love 💚' }
      let(:body) do
        'Using your Zeta 💳 is an easy way to simplify your shared expenses.'
      end
      let(:meta) do
        event.meta.merge(
          alert_id: alert.id,
          grouping: 'overview',
          team_id: user_team.id
        )
      end

      it 'returns the correct push body for individual accounts' do
        account.update(account_type: 'individual')
        expect(subject.body).to eq (
             'Using your Zeta 💳 can help you get smarter about your personal money moves.'
           )
      end
    end

    it 'sends them the reminder to use card email' do
      mail_obj =
        Mailchimp::Journeys.new(user: user, journey_name: 'card_usage_reminder')
      expect(mail_obj).to receive(:process)
      expect(Mailchimp::Journeys).to receive(:new).with(
        user: user,
        journey_name: 'card_usage_reminder'
      ).and_return mail_obj
      subject.process
    end
  end

  describe '#process_async' do
    it 'calls process' do
      expect(subject).to receive(:process)
      subject.process_async
    end
  end
end
