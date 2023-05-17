require 'rails_helper'

RSpec.describe PushNotifications::ScheduleJob, type: :job do
  include ActiveJob::TestHelper

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end

  let(:args) do
    {
      activity_class_name: activity_class_name,
      user_id: user_id,
      title: 'Henlo frend',
      body: 'It is a notification for you',
      priority: 'default',
      meta: {
        cool: true
      }
    }
  end

  let(:user_id) { 999 }
  let(:activity_class_name) { '' }

  subject(:perform_job_later) { described_class.perform_later(**args) }
  subject(:perform_job_now) { described_class.perform_now(**args) }

  it 'queues the job' do
    expect { perform_job_later }.to have_enqueued_job(described_class).with(
      args
    )
  end

  context 'without a real class name' do
    let(:activity_class_name) { 'Something::Non::Existent' }

    it 'does not create a push event' do
      expect(PushNotifications::Creator).to_not receive(:new)
      perform_job_now
    end
  end

  context 'without a real user' do
    it 'does not create a push event' do
      expect(PushNotifications::Creator).to_not receive(:new)

      perform_job_now
    end
  end

  context 'with a real user and activity class' do
    class RealActivity
      EVENT = 'very_real_event'

      def self.send_push_to?(user:)
        true
      end
    end

    let(:push_creator) do
      instance_double('PushNotifications::Creator', create: nil)
    end
    let(:activity_class_name) { 'RealActivity' }
    let(:user) { create(:user) }
    let!(:user_id) { user.id }

    it 'creates a push event' do
      expect(PushNotifications::Creator).to receive(:new).with(
        user: user,
        title: 'Henlo frend',
        body: 'It is a notification for you',
        event: 'very_real_event',
        meta: {
          cool: true
        }
      ).and_return push_creator

      perform_job_now
    end

    context 'when .send_push_to? user returns false' do
      before do
        allow(RealActivity).to receive(:send_push_to?).and_return(false)
      end

      it 'does not create a push event' do
        expect(PushNotifications::Creator).to_not receive(:new)

        perform_job_now
      end
    end
  end
end
