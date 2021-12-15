require 'rails_helper'
require 'support/shared_examples/an_activity'

RSpec.describe Activity::Accounts::OverdrawnReminder do
  let(:account) { create(:account, team: create(:team)) }
  let(:user) { account.users.first }

  let(:event) do
    ActivityEvent.new(
      user: user,
      event: 'overdrawn_reminder',
      meta: {
        id: account.id,
        balance: -1200
      }
    )
  end

  let(:subject) { described_class.new(activity_event: event) }

  before do
    allow_any_instance_of(Accounts::BalancePresenter).to receive(
      :present
    ).and_return OpenStruct.new(total_balance: -1200)
    user.update(pfm_user: create(:pfm_user, first_name: 'Dave'))
  end

  describe 'contants' do
    it 'has the correct value for EVENT' do
      expect(
        Activity::Accounts::OverdrawnReminder::EVENT
      ).to eq 'overdrawn_reminder'
    end

    it 'has the correct value for TITLE' do
      expect(
        Activity::Accounts::OverdrawnReminder::TITLE
      ).to eq '⚠️Alert: Negative account balance.'
    end
  end

  describe '#process' do
    before { Timecop.freeze(Date.parse('2021-01-01').beginning_of_day) }
    after { Timecop.return }

    it_behaves_like 'an activity that creates a push notification' do
      let(:notification_date) { Date.parse('2021-12-28').beginning_of_day }
      let(:title) { Activity::Accounts::OverdrawnReminder::TITLE }
      let(:body) do
        'Please transfer $10.20 into youraccount to bring your account positive.
         If you need help, message your Concierge.'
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
