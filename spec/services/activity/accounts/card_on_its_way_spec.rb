require 'rails_helper'
require 'support/shared_examples/an_activity'

RSpec.describe Activity::Accounts::CardOnItsWay do
  let(:user_team) { account.team }
  let(:account) { create(:account) }
  let(:card) { create(:card, account: account, user: user) }
  let!(:user) { create(:user) }
  let(:event) do
    ActivityEvent.new(
      user: user,
      event: 'account_card_on_its_way',
      meta: {
        id: account.id,
        card_id: card.id
      }
    )
  end
  let(:subject) { described_class.new(activity_event: event) }

  let(:title) { '💳  Made with Love 💳' }

  context 'no account found' do
    it 'sends them an email their card is on the way' do
      mail_obj = CardMailer.sent(user: user, account: account)
      expect(mail_obj).to receive(:deliver)
      expect(CardMailer).to receive(:sent).with(
        user: user,
        account: account
      ).and_return mail_obj
      subject.process
    end

    it_behaves_like 'an activity that creates an alert' do
      let(:body) do
        "Get excited! We're preparing your team #{user_team.name} Zeta card now. Look out for a white envelope over the next 7–14 business days."
      end
      let(:expires_at) { 5.days.from_now }
      let(:team) { user_team }
      let(:meta) { { 'card_id' => card.id, 'id' => account.id } }
    end

    it_behaves_like 'an activity that creates a push notification' do
      let(:body) do
        "Get excited! We're preparing your team #{user_team.name} Zeta card now. Look out for a white envelope over the next 7–14 business days."
      end
      let(:meta) do
        {
          :alert_id => alert.id,
          :grouping => 'physical_cards',
          'id' => account.id,
          'card_id' => card.id,
          :team_id => user_team.id
        }
      end
      let(:no_rollup) { true }
      let(:priority) { nil }
    end
  end

  context 'joint account' do
    it 'returns the correct title' do
      expect(subject.title).to eq('💳  Made with Love 💳')
    end

    it 'returns the correct push body' do
      expect(subject.body).to eq(
        "Get excited! We're preparing your team #{user_team.name} Zeta card now. Look out for a white envelope over the next 7–14 business days."
      )
    end
  end

  context 'individual account' do
    before { account.update(account_type: 'individual') }
    it 'returns the correct title' do
      expect(subject.title).to eq('Be on the lookout  👀 📫')
    end

    it 'returns the correct push body' do
      expect(subject.body).to eq(
        "Your personal account's debit card should arrive within the next 7–14 business days. Keep an eye out for that white envelope."
      )
    end
  end

  context 'miser account' do
    let(:user) { account.users.first }

    it 'sends them an email that their card is on the way' do
      mail_obj = CardMailer.sent(user: user, account: account)
      expect(mail_obj).to receive(:deliver)
      expect(CardMailer).to receive(:sent).with(
        user: user,
        account: account
      ).and_return mail_obj
      subject.process
    end

    it_behaves_like 'an activity that creates an alert' do
      let(:body) do
        "Get excited! We're preparing your team #{user_team.name} Zeta card now. Look out for a white envelope over the next 7–14 business days."
      end
      let(:expires_at) { 5.days.from_now }
      let(:team) { user_team }
      let(:meta) { { 'card_id' => card.id, 'id' => account.id } }
    end

    it_behaves_like 'an activity that creates a push notification' do
      let(:body) do
        "Get excited! We're preparing your team #{user_team.name} Zeta card now. Look out for a white envelope over the next 7–14 business days."
      end
      let(:meta) do
        {
          :alert_id => alert.id,
          :grouping => 'physical_cards',
          'id' => account.id,
          'card_id' => card.id,
          :team_id => user_team.id
        }
      end
      let(:no_rollup) { true }
      let(:priority) { nil }
    end
  end

  describe '#process_async' do
    it 'calls process' do
      expect(subject).to receive(:process)
      subject.process_async
    end
  end
end
