require 'rails_helper'

RSpec.describe Accounts::DirectDeposit::ReminderJob, type: :job do
  include ActiveJob::TestHelper
  let(:account) { create(:account) }
  let(:user) { account.users.first }
  let(:partner) { account.users.second }

  let(:event_name) { 'direct_deposit_reminder' }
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

  it 'creates an activity event for accounts opened 3 days ago with no detected direct deposit' do
    account.update(created_at: 3.days.ago.beginning_of_day)
    account.users.each do |user|
      expect(ActivityEvent).to receive(:create).with(
        event: event_name,
        user: user,
        meta: {
          account_id: account.id,
          push_part: 'pt_1'
        }
      )
    end
    perform
  end

  it 'creates an activity event for accounts two days after first funding transaction posts' do
    account.update(initially_funded_at: 2.days.ago.beginning_of_day + 2.hours)

    account.users.each do |user|
      expect(ActivityEvent).to receive(:create).with(
        event: event_name,
        user: user,
        meta: {
          account_id: account.id,
          push_part: 'pt_2'
        }
      )
    end

    perform
  end

  # it 'creates an activity event for accounts when their third deposit posts' do

  #   account.users.each do |user|
  #     expect(ActivityEvent).to receive(:create).with(
  #       event: event_name,
  #       user: user,
  #       meta: {
  #         account_id: account.id,
  #         push_part: 'pt_3'
  #       }
  #     )
  #   end

  #   perform
  # end
  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
