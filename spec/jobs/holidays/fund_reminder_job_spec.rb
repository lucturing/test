require 'rails_helper'

RSpec.describe Holidays::FundReminderJob, type: :job do
  include ActiveJob::TestHelper

  let(:perform) do
    described_class
      .new
      .perform
      .tap { perform_enqueued_jobs(only: described_class) }
  end
  let(:date) { Date.current }
  let!(:funded_account) { create :account, initially_funded_at: 2.days.ago }
  let!(:funding_pending_account) do
    create :account, first_transfer_scheduled_at: 1.day.ago
  end
  let!(:brand_new_account) { create :account, created_at: date - 15.days }
  let!(:needs_funding_account) { create :account, created_at: date - 16.days }

  before { Timecop.freeze(date) }
  after { Timecop.return }

  it 'enqueues the job' do
    expect { described_class.perform_later }.to change(
      ActiveJob::Base.queue_adapter.enqueued_jobs,
      :size
    ).by(1)
  end

  it 'is in low queue' do
    expect(described_class.new.queue_name).to eq('low')
  end

  context 'if today is not a valid date' do
    let(:date) { Date.parse('2022-01-02') }

    it 'creates no activity events' do
      expect(ActivityEvent).to_not receive(:create)
      perform
    end
  end

  context 'on 12/22/2021' do
    let(:date) { Date.parse('2021-12-22') }

    it 'creates an activity event for each user for unfunded accounts' do
      expect(ActivityEvent).to receive(:create).with(
        user: needs_funding_account.users.first,
        event: Activity::Holidays::FundReminder::EVENT,
        metadata: {
          account_id: needs_funding_account.id,
          date_slug: :dec_22
        }
      )

      expect(ActivityEvent).to receive(:create).with(
        user: needs_funding_account.users.last,
        event: Activity::Holidays::FundReminder::EVENT,
        metadata: {
          account_id: needs_funding_account.id,
          date_slug: :dec_22
        }
      )

      perform
    end
  end

  context 'on 12/24/2021' do
    let(:date) { Date.parse('2021-12-24') }

    it 'creates an activity event for each user for unfunded accounts' do
      expect(ActivityEvent).to receive(:create).with(
        user: needs_funding_account.users.first,
        event: Activity::Holidays::FundReminder::EVENT,
        metadata: {
          account_id: needs_funding_account.id,
          date_slug: :dec_24
        }
      )

      expect(ActivityEvent).to receive(:create).with(
        user: needs_funding_account.users.last,
        event: Activity::Holidays::FundReminder::EVENT,
        metadata: {
          account_id: needs_funding_account.id,
          date_slug: :dec_24
        }
      )

      perform
    end
  end

  context 'on 12/28/2021' do
    let(:date) { Date.parse('2021-12-28') }

    it 'creates an activity event for each user for unfunded accounts' do
      expect(ActivityEvent).to receive(:create).with(
        user: needs_funding_account.users.first,
        event: Activity::Holidays::FundReminder::EVENT,
        metadata: {
          account_id: needs_funding_account.id,
          date_slug: :dec_28
        }
      )

      expect(ActivityEvent).to receive(:create).with(
        user: needs_funding_account.users.last,
        event: Activity::Holidays::FundReminder::EVENT,
        metadata: {
          account_id: needs_funding_account.id,
          date_slug: :dec_28
        }
      )

      perform
    end
  end

  context 'on 12/31/2021' do
    let(:date) { Date.parse('2021-12-31') }

    it 'creates an activity event for each user for unfunded accounts' do
      expect(ActivityEvent).to receive(:create).with(
        user: needs_funding_account.users.first,
        event: Activity::Holidays::FundReminder::EVENT,
        metadata: {
          account_id: needs_funding_account.id,
          date_slug: :dec_31
        }
      )

      expect(ActivityEvent).to receive(:create).with(
        user: needs_funding_account.users.last,
        event: Activity::Holidays::FundReminder::EVENT,
        metadata: {
          account_id: needs_funding_account.id,
          date_slug: :dec_31
        }
      )

      perform
    end
  end

  context 'on 1/04/2022' do
    let(:date) { Date.parse('2022-01-04') }

    it 'creates an activity event for each user for unfunded accounts' do
      expect(ActivityEvent).to receive(:create).with(
        user: needs_funding_account.users.first,
        event: Activity::Holidays::FundReminder::EVENT,
        metadata: {
          account_id: needs_funding_account.id,
          date_slug: :jan_4
        }
      )

      expect(ActivityEvent).to receive(:create).with(
        user: needs_funding_account.users.last,
        event: Activity::Holidays::FundReminder::EVENT,
        metadata: {
          account_id: needs_funding_account.id,
          date_slug: :jan_4
        }
      )

      perform
    end
  end

  context 'on 1/10/2022' do
    let(:date) { Date.parse('2022-01-10') }

    it 'creates an activity event for each user for unfunded accounts' do
      expect(ActivityEvent).to receive(:create).with(
        user: needs_funding_account.users.first,
        event: Activity::Holidays::FundReminder::EVENT,
        metadata: {
          account_id: needs_funding_account.id,
          date_slug: :jan_10
        }
      )

      expect(ActivityEvent).to receive(:create).with(
        user: needs_funding_account.users.last,
        event: Activity::Holidays::FundReminder::EVENT,
        metadata: {
          account_id: needs_funding_account.id,
          date_slug: :jan_10
        }
      )

      perform
    end
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
