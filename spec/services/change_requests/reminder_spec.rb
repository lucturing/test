require 'rails_helper'

RSpec.describe ChangeRequests::Reminder do
  include ActiveJob::TestHelper
  let!(:user) { create :user }
  let(:request) { create :info_change_request, user: user }

  subject { described_class.new(request: request) }

  describe '.enqueue_all' do
    let!(:too_recent) do
      create :info_change_request, created_at: 22.hours.ago, user: user
    end
    let!(:already_sent) do
      create :info_change_request,
             created_at: 36.hours.ago,
             user: user,
             reminder_sent_at: 10.minutes.ago
    end
    let!(:has_docs) do
      create :info_change_request,
             :submitted,
             created_at: 36.hours.ago,
             user: user,
             assets: create_list(:asset, 1)
    end
    let!(:request) do
      create :info_change_request, created_at: 36.hours.ago, user: user
    end

    it 'enqueues job for those that need it' do
      expect { described_class.enqueue_all }.to enqueue_job(
          ChangeRequests::ReminderJob
        )
        .with(request_id: request.id)
        .on_queue(:low)
    end

    it 'does not enqueue job for those that dont need it' do
      expect { described_class.enqueue_all }.to_not(
        enqueue_job(ChangeRequests::ReminderJob)
          .with(request_id: too_recent.id)
          .with(request_id: has_docs.id)
      )
    end
  end

  describe '#process' do
    it 'sends the reminder email' do
      expect(ChangeRequestMailer).to receive(:reminder)
        .with(request: request) { double(deliver: true) }
      subject.process
    end

    it 'sets the reminder-sent timestamp' do
      expect { subject.process }.to change { request.reload.reminder_sent_at }
        .from(nil)
        .to(a_kind_of(Time))
    end
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
