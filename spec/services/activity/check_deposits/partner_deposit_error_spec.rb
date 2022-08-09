require 'rails_helper'
require 'support/shared_examples/an_activity'

RSpec.describe Activity::CheckDeposits::PartnerDepositError do
  let(:user_team) { create(:team) }
  let(:account) { create(:account, :miser) }
  let!(:team_account) do
    create(:account_team, account: account, team: user_team)
  end
  let!(:sansa) { account.users.first }
  let(:user) { account.users.last }
  let(:event) do
    ActivityEvent.new(
      user: user,
      event: 'partner_deposit_error',
      meta: {
        id: check_deposit.id
      }
    )
  end
  let(:check_deposit) do
    create :check_deposit,
           creator: sansa,
           amount_in_cents: 3000,
           account: account
  end
  let(:subject) { described_class.new(activity_event: event) }

  describe '#process' do
    it_behaves_like 'an activity that creates an alert' do
      let(:title) { 'Alert: Check deposit error' }
      let(:body) do
        "There was an error with #{sansa.first_name.possessive} $30.00 check. Tap here to resend."
      end
      let(:source) { check_deposit }
      let(:meta) { event.meta.merge(grouping: 'check_deposit') }
      let(:team) { user_team }
    end

    it_behaves_like 'an activity that creates a push notification' do
      let(:title) { 'Alert: Check deposit error' }
      let(:body) do
        "There was an error with #{sansa.first_name.possessive} $30.00 check. Tap here to resend."
      end
      let(:meta) do
        event.meta.merge(
          alert_id: alert.id,
          grouping: 'check_deposit',
          team_id: user_team.id
        )
      end
    end

    it_behaves_like 'it creates an fyi alert'
  end

  describe '#process_async' do
    it 'calls process' do
      expect(subject).to receive(:process)
      subject.process_async
    end
  end
end
