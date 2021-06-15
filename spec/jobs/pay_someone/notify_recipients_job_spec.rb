require 'rails_helper'

RSpec.describe PaySomeone::NotifyRecipientsJob, type: :job do
  include ActiveJob::TestHelper
  let!(:account) { create(:account) }
  let(:cp) do
    create(
      :counterparty,
      creator: account.users.first, name: 'Bobert the Builder'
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
  let(:bcp) do
    create(
      :bill_counterparty,
      creator: account.users.first, name: 'Bobbie the Builder', account: account
    )
  end
  let(:bp) do
    create(
      :bill_payment,
      creator: account.users.first,
      context: PaySomeone::Query::CONTEXT,
      bill_counterparty: bcp,
      amount_in_cents: 12_345,
      account: account,
      from: account,
      due_date: 10.days.from_now,
      deliver_by_date: 10.days.from_now
    )
  end

  let(:xfer_perform) do
    described_class.new.perform(obj_type: 'Transfer', obj_id: xfer.id)
  end
  let(:bp_perform) do
    described_class.new.perform(obj_type: 'BillPayment', obj_id: bp.id)
  end

  it 'enqueues the job' do
    expect {
      described_class.perform_later(obj_id: xfer.id, obj_type: xfer.class.to_s)
    }.to change(ActiveJob::Base.queue_adapter.enqueued_jobs, :size).by(1)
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

  it 'mails the right mailer for a bill payment' do
    mailer = BillPaymentMailer.counterparty_notification(bill_payment: bp)
    expect(mailer).to receive(:deliver)
    expect(BillPaymentMailer).to receive(:counterparty_notification).with(
      bill_payment: bp
    ).and_return mailer

    bp_perform
    expect(bp.reload.counterparty_notified_at).to_not eq nil
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
