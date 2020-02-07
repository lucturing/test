require 'rails_helper'

RSpec.describe PushNotifications::MetaRollup do
  let(:rollup) { PushRollup.new }
  let(:subject) { described_class.new(push_rollup: rollup) }

  describe '#new' do
    it 'expects an argument' do
      expect { described_class.new }.to raise_error(ArgumentError)
      expect{ described_class.new(push_rollup: OpenStruct.new) }.to_not raise_error
    end
  end

  describe '#to_h' do
    context 'a single push event' do
      let(:event) { PushEvent.new(push_rollup: rollup, meta: { dog: 'cat'}) }

      before do
        expect(rollup).to receive(:push_events).and_return [event]
      end

      it 'returns the hash of the single event' do
        expect(subject.to_h).to eq({ 'dog' => 'cat' })
      end
    end

    context 'a multiple push events' do
      let(:event) { PushEvent.new(push_rollup: rollup, meta: { dog: 'cat'}) }
      let(:event2) { PushEvent.new(push_rollup: rollup, meta: { bird: 'ostrich' }) }

      before do
        expect(rollup).to receive(:push_events).and_return [event, event2]
      end

      it 'returns the hash of the single event' do
        expect(subject.to_h).to eq({ 'dog' => 'cat', 'bird' => 'ostrich' })
      end
    end
  end
end