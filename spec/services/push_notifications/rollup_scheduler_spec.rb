require 'rails_helper'

# Test the gem interface so we're not blindsided by API changes
RSpec.describe PushNotifications::RollupScheduler do
  describe '#in_delivery_window?' do
    let(:subject) { described_class.new(push_rollup: nil) }

    PushNotifications::RollupScheduler::AVAILABLE_UTC_HOURS.map do |hour|
      it "returns true for the #{hour} hour UTC" do
        Timecop.freeze(Time.parse("2018-12-20 #{hour}:00:00 UTC")) do
          expect(subject.in_delivery_window?).to eq true
        end
      end
    end

    (6..11).to_a.map do |hour|
      it "returns false for the #{hour} hour UTC" do
        Timecop.freeze(Time.parse("2018-12-20 #{hour}:00:00 UTC")) do
          expect(subject.in_delivery_window?).to eq false
        end
      end
    end
  end

  describe '#next_delivery_time' do
    let(:subject) { described_class.new(push_rollup: nil) }

    context 'when in the delivery window' do
      it 'returns the current time' do
        Timecop.freeze(Time.parse('2018-12-20 16:00:00 UTC')) do
          expect(subject.next_delivery_time.to_i).to eq Time.parse(
               '2018-12-20 16:00:00 UTC'
             ).to_i
        end
      end
    end

    context 'outside the delivery window' do
      it 'returns the next day at 15:00 UTC' do
        expected = Time.parse('2018-12-20 12:00:00 UTC')
        Timecop.freeze(Time.parse('2018-12-20 08:00:00 UTC')) do
          expect(subject.next_delivery_time).to eq expected
        end
      end
    end
  end

  describe '#enqueue' do
    context 'when in the delivery window' do
      let(:push_rollup) { create(:push_rollup) }
      let(:subject) { described_class.new(push_rollup: push_rollup) }

      before do
        allow_any_instance_of(PushRollup).to receive(
          :enqueue_for_delivery
        ).and_return true
        expect(subject).to receive(:in_delivery_window?).and_return true
      end

      it 'enqueues a job for immediately if not specified' do
        Timecop.freeze do
          expect(PushNotifications::RollupDeliveryJob).to receive(:set)
            .with(wait_until: 5.seconds.from_now)
            .and_call_original

          subject.enqueue
        end
      end

      it 'enqueues a job for the specified time when provided' do
        t = 10.minutes.from_now
        expect(PushNotifications::RollupDeliveryJob).to receive(:set)
          .with(wait_until: t)
          .and_call_original
        subject.enqueue(deliver_at: t)
      end
    end
  end
end
