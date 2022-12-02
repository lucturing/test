require 'rails_helper'

RSpec.describe AccountApplications::ApprovedMailerJob, type: :job do
  include ActiveJob::TestHelper

  it 'enqueues the job' do
    expect { described_class.perform_later }.to change(
      ActiveJob::Base.queue_adapter.enqueued_jobs,
      :size
    ).by(1)
  end

  it 'is in the low queue' do
    expect(described_class.new.queue_name).to eq('low')
  end

  context 'joint account' do
    it 'triggers the mailer when the account needs funding' do
      account = create(:account)
      account.users.each do |user|
        expect(AccountApplicationMailer).to receive(:approved)
          .with(user, account: account, needs_funding: true)
          .and_call_original
      end
      described_class.new.perform(id: account.id)
    end

    it 'triggers the mailer when the account doesnt need funding' do
      account = create(:account)
      account.update(first_transfer_scheduled_at: 1.minutes.ago)
      account.users.each do |user|
        expect(AccountApplicationMailer).to receive(:approved)
          .with(user, account: account, needs_funding: false)
          .and_call_original
      end
      described_class.new.perform(id: account.id)
    end
  end

  context 'individual account' do
    it 'triggers the mailer' do
      account = create(:account, account_type: 'individual')
      account.users.each do |user|
        expect(AccountApplicationMailer).to receive(
            :individual_account_approved
          )
          .with(user: user)
          .and_call_original
      end
      described_class.new.perform(id: account.id)
    end
  end
end
