require 'rails_helper'

RSpec.describe PaySomeone::ReminderJob, type: :job do
  include ActiveJob::TestHelper
  let_it_be(:user) { create :user, :with_account }
  let_it_be(:other_user) { create :user, :with_account }

  let_it_be(:payment_today) do
    create(:transfer, :bill_payment, creator: user, process_on: Date.current)
  end
  let_it_be(:check_payment_tomorow) do
    create(
      :transfer,
      :bill_payment,
      creator: user,
      process_on: Date.current + 1.day
    )
  end
  let_it_be(:ach_payment_tomorow) do
    create(
      :transfer,
      :bill_payment,
      :ach_credit,
      creator: user,
      process_on: Date.current + 1.day
    )
  end
  let_it_be(:payment_tomorow_already_sent) do
    create(
      :transfer,
      :bill_payment,
      creator: user,
      reminder_sent_at: Time.current,
      process_on: Date.current + 1.day
    )
  end
  let_it_be(:other_payment_tomorow) do
    create(
      :transfer,
      :bill_payment,
      creator: other_user,
      process_on: Date.current + 1.day
    )
  end

  let(:mailer_double) { double('TransferMailer', deliver: true) }

  it 'enqueues the job' do
    expect { described_class.perform_later }.to have_enqueued_job(
      described_class
    ).on_queue(:low)
  end

  it 'sends an email to users with transfers sending tomorrow from bill payments' do
    expect(TransferMailer).to receive(:reminder).with(
      transfers: [check_payment_tomorow, ach_payment_tomorow],
      user: user
    ).and_return mailer_double

    expect(TransferMailer).to receive(:reminder).with(
      transfers: [other_payment_tomorow],
      user: other_user
    ).and_return mailer_double

    subject.perform_now
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
