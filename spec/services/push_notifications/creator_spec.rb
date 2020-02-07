require 'rails_helper'

RSpec.describe PushNotifications::Creator do
  describe '#new' do
    it 'expects a user argument' do
      expect { described_class.new(title: '', body: '', event: '') }.to raise_error(ArgumentError)
    end

    it 'expects a title argument' do
      expect { described_class.new(user: nil, body: '', event: '') }.to raise_error(ArgumentError)
    end

    it 'expects a body argument' do
      expect { described_class.new(title: '', user: nil, event: '') }.to raise_error(ArgumentError)
    end

    it 'expects an event argument' do
      expect { described_class.new(title: '', user: nil, body: '') }.to raise_error(ArgumentError)
    end
  end

  describe '#create' do
    let(:user) { create(:user) }
    let!(:device_token) { create(:device_token, user: user) }

    subject { described_class.new(user: user, title: 'hi', body: 'body', event: 'evt') }

    context 'no device tokens' do
      before do
        device_token.destroy
      end

      it 'returns nil' do
        expect { subject.create }.to change(PushEvent, :count).by(0)
        expect { subject.create }.to change(PushRollup, :count).by(0)
        expect(subject.create).to eq nil
      end
    end

    context 'no existing rollup' do
      it 'creates the push event record' do
        expect { subject.create }.to change(PushEvent, :count).by(1)
      end

      it 'creates a new rollup record' do
        expect { subject.create }.to change(PushRollup, :count).by(1)
      end

      it 'associates the new event to a rollup' do
        rollup = subject.create
        expect(rollup.push_rollup).to_not eq nil
      end

      it 'enqueues the new push rollup for delivery' do
        expect_any_instance_of(PushRollup).to receive(:enqueue_for_delivery)
        subject.create
      end

      it 'enqueus the new push rollup for delivery at the specified time if provided' do
        t = 10.minutes.from_now
        expect_any_instance_of(PushRollup).to receive(:enqueue_for_delivery).with(deliver_at: t)
        subject.deliver_at = t
        subject.create
      end
    end

    context 'existing rollup' do
      let!(:existing) { create(:push_rollup, user: user, event: 'evt') }

      it 'creates the push event record' do
        expect { subject.create }.to change(PushEvent, :count).by(1)
      end

      it 'does not create a new rollup record' do
        expect { subject.create }.to change(PushRollup, :count).by(0)
      end

      it 'associates the new event to the existing rollup' do
        rollup = subject.create
        expect(rollup.push_rollup).to eq existing.reload
      end

      it 'enqueues the existing push rollup for delivery' do
        expect_any_instance_of(PushRollup).to receive(:enqueue_for_delivery).and_call_original
        subject.create
        expect(subject.push_rollup.enqueued_at).to_not eq nil
      end

      context 'when we dont want a rollup' do
        it 'creates a new push rollup even though one exists' do
          expect(PushRollup.count).to eq 1
          subject.no_rollup = true
          expect { subject.create }.to change(PushRollup, :count).by(1)
        end
      end
    end
  end
end
