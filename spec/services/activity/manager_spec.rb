require 'rails_helper'

RSpec.describe Activity::Manager do
  let(:event) { ActivityEvent.new }
  let(:subject) { described_class.new(activity_event: event) }

  describe 'PROCESSORS' do
    it 'has the correct processor for user_created' do
      expect(Activity::Manager::PROCESSORS[:user_created]).to eq Activity::UserCreated
    end
  end

  describe '#handle_async?' do
    it 'returns true if the async value is set in meta' do
      event.meta = { async: true }
      expect(subject.handle_async?).to eq true
    end

    it 'returns false if the async value is set in meta' do
      event.meta = { async: false }
      expect(subject.handle_async?).to eq false
    end

    it 'returns false if the async value is not set in meta' do
      expect(event.meta).to eq({})
      expect(subject.handle_async?).to eq false
    end
  end

  describe '#process' do
    it 'raises an error if there isnt a valid processor' do
      expect do
        described_class.new(
          activity_event: ActivityEvent.new(event: 'bogus')
        ).process
      end.to raise_error NotImplementedError
    end

    it 'calls #process_async on the processor if not async' do
      expect_any_instance_of(Activity::UserCreated).to receive(:send).with(:process_async)
      described_class.new(
        activity_event: ActivityEvent.new(event: 'user_created', meta: { async: true })
      ).process
    end

    it 'calls #process on the processor if not async' do
      expect_any_instance_of(Activity::UserCreated).to receive(:send).with(:process)
      described_class.new(
        activity_event: ActivityEvent.new(event: 'user_created')
      ).process
    end
  end
end