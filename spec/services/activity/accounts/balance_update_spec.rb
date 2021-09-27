require 'rails_helper'
require 'support/shared_examples/an_activity'

RSpec.describe Activity::Accounts::BalanceUpdate do
  let(:account) { create(:account, team: create(:team)) }
  let(:user) { account.users.first }
  let(:event) do
    ActivityEvent.new(
      user: user,
      event: 'balance_update',
      meta: {
        id: account.id,
        balance: 120
      }
    )
  end
  let(:subject) { described_class.new(activity_event: event) }

  before { user.update(pfm_user: create(:pfm_user, first_name: 'Dave')) }

  describe 'contants' do
    it 'has the correct value for EVENT' do
      expect(Activity::Accounts::BalanceUpdate::EVENT).to eq 'balance_update'
    end
  end

  describe '#process' do
    before { Timecop.freeze(Date.parse('2021-01-01').beginning_of_day) }
    after { Timecop.return }

    it_behaves_like 'an activity that creates a push notification' do
      let(:title) { '☀️ Morning Dave' }
      let(:body) { 'Your available to spend balance is $1.20.' }
      let(:meta) do
        {
          'id' => account.id,
          'balance' => 120,
          :grouping => 'overview',
          :team_id => account.team.id
        }
      end
      let(:no_rollup) { true }
      let(:priority) { 'high' }
    end

    context 'presents a different greeting depending on the day' do
      before { Timecop.freeze(notification_date) }
      after { Timecop.return }

      it_behaves_like 'an activity that creates a push notification' do
        let(:notification_date) { Date.parse('2021-01-19').beginning_of_day }
        let(:title) { '👯 Cheers Dave' }
        let(:body) { 'Your available to spend balance is $1.20.' }
        let(:meta) do
          {
            'id' => account.id,
            'balance' => 120,
            :grouping => 'overview',
            :team_id => account.team.id
          }
        end
        let(:no_rollup) { true }
        let(:priority) { 'high' }
      end

      it_behaves_like 'an activity that creates a push notification' do
        let(:notification_date) { Date.parse('2021-01-02').beginning_of_day }
        let(:title) { '🐴 Howdy Dave' }
        let(:body) { 'Your available to spend balance is $1.20.' }
        let(:meta) do
          {
            'id' => account.id,
            'balance' => 120,
            :grouping => 'overview',
            :team_id => account.team.id
          }
        end
        let(:no_rollup) { true }
        let(:priority) { 'high' }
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
