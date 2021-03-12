require 'rails_helper'

RSpec.describe PushNotifications::RollupDismisser do
  let(:push_rollup) { create(:push_rollup) }
  let(:rollup_id) { push_rollup.id }

  let(:subject) { described_class.new(rollup_id: rollup_id) }

  describe '#initialize' do
    it 'requires a rollup_id as an argument' do
      expect { described_class.new }.to raise_error ArgumentError
    end
  end

  describe '#dismiss' do
    context 'rollup cannot be found' do
      let(:rollup_id) { 'beep borp' }

      it 'returns false' do
        expect(subject.dismiss).to be false
      end

      it 'populates errors' do
        subject.dismiss
        expect(subject.errors).to eq(['Push event rollup could not be found.'])
      end
    end

    context 'rollup has no events with linked Alerts' do
      let!(:push_events) do
        create_list(:push_event, 3, push_rollup: push_rollup)
      end

      it 'returns alerts' do
        expect(subject.dismiss).to eq push_events
      end

      it 'does not populate errors' do
        subject.dismiss
        expect(subject.errors).to eq([])
      end
    end

    context 'rollup has events with linked Alerts' do
      let(:right_about_now) { Time.current.beginning_of_minute }
      let(:alerts) { create_list :alert, 2 }
      let!(:event_1) do
        create :push_event,
               push_rollup: push_rollup, meta: { 'alert_id' => alerts.first.id }
      end
      let!(:event_2) { create :push_event, push_rollup: push_rollup, meta: {} }
      let!(:event_3) do
        create :push_event,
               push_rollup: push_rollup,
               meta: { 'alert_id' => alerts.second.id }
      end

      it 'dismisses these Alerts' do
        Timecop.freeze(right_about_now) do
          expect { subject.dismiss }.to change {
            alerts.map { |a| a.reload.dismissed_at }
          }.from([nil, nil]).to([right_about_now, right_about_now])
        end
      end
    end
  end
end
