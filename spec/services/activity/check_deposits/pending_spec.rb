require 'rails_helper'

RSpec.describe Activity::CheckDeposits::Pending do
  let(:user_team) { create(:team) }
  let(:account) { create(:account, :miser) }
  let!(:team_account) do
    create(:account_team, account: account, team: user_team)
  end
  let!(:user) { account.users.first }
  let(:user) { account.users.last }
  let(:event) do
    ActivityEvent.new(
      user: user,
      event: 'partner_deposit_pending',
      meta: {
        id: check_deposit.id
      }
    )
  end
  let(:check_deposit) do
    create :check_deposit,
           creator: user,
           amount_in_cents: 3000,
           account: account
  end
  let(:subject) { described_class.new(activity_event: event) }

  describe '#process' do
    it 'sends an email to each user on the account' do
      expect(check_deposit).to receive_message_chain(
        :account,
        :users
      ).and_return [user]
      expect(subject).to receive(:deposit)
        .at_least(1)
        .times
        .and_return(check_deposit)
      expect(CheckDepositMailer).to receive(:pending)
        .with(check_deposit: check_deposit, user: user)
        .and_call_original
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
