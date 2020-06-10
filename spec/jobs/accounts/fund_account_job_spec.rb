require 'rails_helper'

RSpec.describe Accounts::FundAccountJob, type: :job do
  include ActiveJob::TestHelper
  let!(:account) do
    create(:account, created_at: 14.days.ago, initially_funded_at: nil)
  end
  let!(:account2) do
    create(:account, created_at: 14.days.ago, initially_funded_at: 5.days.ago)
  end
  let!(:account3) do
    create(:account, created_at: 15.days.ago, initially_funded_at: nil)
  end

  let(:perform) { described_class.new.perform }

  it 'enqueues the job' do
    expect { described_class.perform_later }.to change(
      ActiveJob::Base.queue_adapter.enqueued_jobs,
      :size
    ).by(1)
  end

  it 'is in low queue' do
    expect(described_class.new.queue_name).to eq('low')
  end

  it 'sends the account mailer for each account thats eligible' do
    account.account_ownerships.last.destroy
    mail_obj = AccountMailer.fund_account(user: account.users.first)
    expect(mail_obj).to receive(:deliver)
    expect(AccountMailer).to receive(:fund_account).with(
      user: account.users.first
    ).and_return mail_obj
    perform
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
