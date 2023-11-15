RSpec.shared_examples 'an activity that creates an alert' do
  let(:alert) { create :alert }
  let(:creator) do
    PushNotifications::Creator.new(user: user, title: '', body: '', event: '')
  end

  # default values, clobber as desired
  let(:expires_at) { nil }
  let(:meta) { nil }
  let(:source) { nil }
  let(:team) { nil }
  let(:event_name) { described_class::EVENT }

  it 'can be processed by the Activity Manager' do
    expect(
      Activity::Manager::PROCESSORS[described_class::EVENT.to_sym]
    ).to eq described_class
  end

  it 'creates an alert for the user' do
    Timecop.freeze(Time.current.beginning_of_minute) do
      expect(Alert).to receive(:create).with(
        {
          user: user,
          title: title,
          subtitle: body,
          event: event_name,
          expires_at: expires_at,
          meta: meta,
          source: source,
          team: team
        }.compact
      ).and_return alert

      allow(PushNotifications::Creator).to receive(:new).and_return creator
      subject.process
    end
  end
end

RSpec.shared_examples 'an activity that creates a push notification' do
  let!(:device_token) { create(:device_token, user: user) }

  let(:alert) { create :alert }
  let(:creator) do
    PushNotifications::Creator.new(user: user, title: '', body: '', event: '')
  end

  # default values, clobber as desired
  let(:no_rollup) { nil }
  let(:priority) { nil }
  let(:meta) { nil }
  let(:event_name) { described_class::EVENT }
  let(:deliver_now) { nil }

  it 'can be processed by the Activity Manager' do
    expect(
      Activity::Manager::PROCESSORS[event_name.to_sym]
    ).to eq described_class
  end

  it 'creates a push notification to the user' do
    allow(Alert).to receive(:create).and_return alert

    expect(PushNotifications::Creator).to receive(:new).with(
      {
        user: user,
        title: title,
        body: body,
        event: event_name,
        meta: meta,
        no_rollup: no_rollup,
        priority: priority,
        deliver_now: deliver_now
      }.compact
    ).and_return creator
    subject.process
  end
end

RSpec.shared_examples 'an activity that schedules a push notification' do
  include ActiveJob::TestHelper

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end

  let(:alert) { create :alert }
  let(:creator) do
    PushNotifications::Creator.new(user: user, title: '', body: '', event: '')
  end

  # default values, clobber as desired
  let(:no_rollup) { nil }
  let(:priority) { nil }
  let(:meta) { nil }
  let(:queue_name) { 'low' }

  it 'schedules a push notification to the user' do
    Timecop.freeze(Time.current.beginning_of_minute) do
      allow(Alert).to receive(:create).and_return alert

      expect { subject.process }.to have_enqueued_job(
          PushNotifications::ScheduleJob
        )
        .with(
          {
            activity_class_name: described_class.name,
            user_id: user.id,
            title: title,
            body: body,
            meta: meta,
            priority: priority,
            no_rollup: no_rollup
          }.compact
        )
        .at(schedule_date)
        .on_queue(queue_name)
    end
  end

  it 'defines logic to confirm push should be sent' do
    expect(described_class).to respond_to :send_push_to?
    expect(described_class.send_push_to?(user: user)).to be_in([true, false])
  end
end

RSpec.shared_examples 'it creates a todo alert' do
  let(:creator) do
    PushNotifications::Creator.new(user: user, title: '', body: '', event: '')
  end
  before do
    allow(PushNotifications::Creator).to receive(:new).and_return creator
  end

  it 'responds to #todo? correctly' do
    subject.process
    expect(Alert.last&.todo?).to be true
  end

  it 'uses the correct CTA' do
    subject.process
    expect(Alert.last&.cta).to eq cta
  end
end

RSpec.shared_examples 'it creates an fyi alert' do
  let(:creator) do
    PushNotifications::Creator.new(user: user, title: '', body: '', event: '')
  end
  before do
    allow(PushNotifications::Creator).to receive(:new).and_return creator
  end

  it 'responds to #todo? correctly' do
    subject.process
    expect(Alert.last.todo?).to be false
  end
end
