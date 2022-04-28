require 'rails_helper'

RSpec.describe PaySomeone::NotifyRecipientsJob, type: :job do
  include ActiveJob::TestHelper
  let!(:account) { create(:account) }
  let(:cp) do
    create(
      :counterparty,
      creator: account.users.first,
      name: 'Bobert the Builder'
    )
  end
  let!(:xfer) do
    create(
      :transfer,
      context: PaySomeone::Query::CONTEXT,
      from: account,
      to: cp,
      creator: account.users.first,
      amount_in_cents: 54_321
    )
  end

  let(:xfer_perform) do
    described_class.new.perform(obj_type: 'Transfer', obj_id: xfer.id)
  end

  it 'enqueues the job' do
    expect {
      described_class.perform_later(obj_id: xfer.id, obj_type: xfer.class.to_s)
    }.to have_enqueued_job(described_class)
  end

  it 'is in the low queue' do
    expect(described_class.new.queue_name).to eq('low')
  end

  it 'mails the right mailer for a transfer' do
    mailer = TransferMailer.counterparty_notification(transfer: xfer)
    expect(mailer).to receive(:deliver)
    expect(TransferMailer).to receive(:counterparty_notification).with(
      transfer: xfer
    ).and_return mailer

    xfer_perform
    expect(xfer.reload.counterparty_notified_at).to_not eq nil
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
