require 'rails_helper'

RSpec.describe Mailers::SubscriptionTrialEndingJob, type: :job do
  include ActiveJob::TestHelper
  let!(:new_subscription) do
    create(
      :subscription,
      :active,
      first_billing_date: 30.days.from_now,
      free_trial_ends_on: 30.days.from_now
    )
  end

  let!(:ending_subscription) do
    create(
      :subscription,
      :active,
      first_billing_date: 5.days.from_now,
      free_trial_ends_on: 5.days.from_now
    )
  end

  let!(:canceled_subscription) do
    create(
      :subscription,
      status: :canceled,
      first_billing_date: 5.days.from_now,
      free_trial_ends_on: 5.days.from_now
    )
  end

  let(:perform) { described_class.new.perform }

  it 'enqueues the job' do
    expect { described_class.perform_later }.to have_enqueued_job(
      described_class
    ).on_queue('low')
  end

  it 'enqueues the jobs for the correct subscriptions' do
    expect { perform }.to have_enqueued_job(described_class)
      .on_queue('low')
      .exactly(1)
      .times
      .with(subscription_id: ending_subscription.id)
  end

  context 'when given a subscription id' do
    let(:perform) do
      described_class.new.perform(subscription_id: ending_subscription.id)
    end

    it 'sends the email' do
      expect(ZetaPlusMailer).to receive(:trial_end_reminder)
        .with(
          user: ending_subscription.billing_account.owners.first,
          subscription: ending_subscription
        ) { double('mailer', deliver: true) }
      expect(ZetaPlusMailer).to receive(:trial_end_reminder)
        .with(
          user: ending_subscription.billing_account.owners.last,
          subscription: ending_subscription
        ) { double('mailer', deliver: true) }

      perform
    end
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
