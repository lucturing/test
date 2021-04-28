require 'rails_helper'

RSpec.describe Activity::Accounts::LowBalanceCloseWarning do
  let(:account) do
    create(:account, last_current_balance: 0, created_at: 71.days.ago)
  end
  let(:user) { account.users.first }
  let(:event) do
    ActivityEvent.new(
      user: user, event: 'low_balance_close_warning', meta: { id: account.id }
    )
  end
  let(:subject) { described_class.new(activity_event: event) }

  describe 'contants' do
    it 'has the correct value for EVENT' do
      expect(
        Activity::Accounts::LowBalanceCloseWarning::EVENT
      ).to eq 'low_balance_close_warning'
    end
  end

  describe '#process' do
    it 'sends the account close warning' do
      expect(subject).to receive(:account).at_least(1).times.and_return account
      expect(account).to receive(:inactive_close_date).at_least(1)
        .times.and_return 20.days.from_now
      mailer = AccountMailer.account_close_warning(user: user, account: account)
      expect(AccountMailer).to receive(:account_close_warning).with(
        user: user, account: account
      ).and_return mailer
      subject.process
    end

    it 'does not send if the account doesnt have a close date' do
      mailer = AccountMailer.account_close_warning(user: user, account: account)
      expect(AccountMailer).to_not receive(:account_close_warning)
      subject.process
    end

    it 'does not send if the user has already received the email' do
      EmailLog.create(
        user: user,
        email: user.email,
        mailer_class: 'AccountMailer',
        mailer: 'account_close_warning'
      )
      mailer = AccountMailer.account_close_warning(user: user, account: account)
      expect(AccountMailer).to_not receive(:account_close_warning)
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
