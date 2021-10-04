require 'rails_helper'
require 'support/shared_examples/an_activity'

RSpec.describe Activity::Accounts::CardOnItsWay do
  let(:user_team) { create(:team) }
  let(:account) { create(:account, :miser) }
  let!(:team_account) do
    create(:account_team, account: account, team: user_team)
  end

  let!(:user) { create(:user) }
  let(:event) do
    ActivityEvent.new(
      user: user,
      event: 'account_card_on_its_way',
      meta: {
        id: account.id
      }
    )
  end
  let(:subject) { described_class.new(activity_event: event) }

  let(:title) { '💳  Made with Love 💳' }

  context 'no account found' do
    it 'sends them an email their card is on the way' do
      mail_obj = CardMailer.sent(user: user)
      expect(mail_obj).to receive(:deliver)
      expect(CardMailer).to receive(:sent).with(user: user).and_return mail_obj
      subject.process
    end

    it_behaves_like 'an activity that creates an alert' do
      let(:body) do
        "Get excited! We’re preparing your Zeta cards now.\nLook out for a green envelope over the next 7 days."
      end
      let(:expires_at) { 5.days.from_now }
      let(:team) { user_team }
    end

    it_behaves_like 'an activity that creates a push notification' do
      let(:body) { 'Get excited! We’re preparing your Zeta cards now.' }
      let(:meta) do
        {
          :alert_id => alert.id,
          :grouping => 'overview',
          'id' => account.id,
          :team_id => user_team.id
        }
      end
      let(:no_rollup) { true }
      let(:priority) { nil }
    end
  end

  context 'miser account' do
    let(:user) { account.users.first }

    it 'sends them an email their card is on the way' do
      mail_obj = CardMailer.sent(user: user)
      expect(mail_obj).to receive(:deliver)
      expect(CardMailer).to receive(:sent).with(user: user).and_return mail_obj
      subject.process
    end

    it_behaves_like 'an activity that creates an alert' do
      let(:body) do
        "Get excited! We’re preparing your Zeta cards now.\nLook out for a green envelope over the next 7 days."
      end
      let(:expires_at) { 5.days.from_now }
      let(:team) { user_team }
    end

    it_behaves_like 'an activity that creates a push notification' do
      let(:body) { 'Get excited! We’re preparing your Zeta cards now.' }
      let(:meta) do
        {
          :alert_id => alert.id,
          :grouping => 'overview',
          'id' => account.id,
          :team_id => user_team.id
        }
      end
      let(:no_rollup) { true }
      let(:priority) { nil }
    end
  end

  context 'fbo account' do
    let!(:account) { create(:account, :fbo) }
    let(:user) { account.users.first }
    let(:event) do
      ActivityEvent.new(
        user: user,
        event: Activity::Accounts::CardOnItsWay::EVENT,
        meta: {
          id: account.id
        }
      )
    end

    it 'sends the fbo specific mailer' do
      mailer = FboOptInMailer.account_open(user: user)
      expect(mailer).to receive(:deliver)
      expect(FboOptInMailer).to receive(:account_open).with(
        user: user
      ).and_return mailer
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
