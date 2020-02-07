require 'rails_helper'

RSpec.describe PushNotifications::ReceiptChecker do
  let!(:push_rollup) { create(:push_rollup) }
  let(:message_id) { "7382f928-0f34-4293-b4bb-cadb01882e76" }
  let!(:log) do
    PushNotificationLog.create(
      payload: {
        "to" => "REDACTED",
        "body" => "Test Split\nYou owe $12.50",
        "data" => {
          "body" => "Test Split\nYou owe $12.50",
          "type" => "split",
          "title" => "Courtney split a transaction with you"
        },
        "title" => "Courtney split a transaction with you"
      },
      response: { "id" => message_id, "status" => "ok" },
      token: "REDACTED",
      push_rollup: push_rollup
    )
  end

  let(:subject) { described_class.new(log: log) }

  describe '#initialize' do
    it 'requires a log as an argument' do
      expect { described_class.new }.to raise_error ArgumentError
    end
  end

  describe '#response' do
    it 'returns nil if the log doesnt have an id it can parse' do
      log.response = {}
      expect(subject.response).to eq nil
    end

    it 'returns the raw response from the Expo::Receipt adapter' do
      expect(Expo::Receipt).to receive(:new).with(id: message_id).and_call_original
      expect_any_instance_of(Expo::Receipt).to receive(:fetch).and_return({ hi: 'friend' }.to_json)
      expect(subject.response).to eq({ hi: 'friend' }.to_json)
    end
  end

  describe '#process' do
    let(:response) { "{\"data\":{\"7382f928-0f34-4293-b4bb-cadb01882e76\":{\"status\":\"ok\"}}}" }

    context 'bad response' do
      it 'should return false if the response is bad' do
        allow_any_instance_of(Expo::Receipt).to receive(:fetch).and_return({})
        expect(subject.process).to eq false
      end
    end

    context 'good response' do
      before do
        allow_any_instance_of(Expo::Receipt).to receive(:fetch).and_return JSON.parse(response)
      end

      it 'updates the push rollup with the status' do
        subject.process
        expect(push_rollup.reload.status).to eq 'ok'
      end

      it 'updates the log with the receipt response' do
        subject.process
        expect(log.reload.receipt).to eq({ 'status' => 'ok' })
      end

      # it 'calls to mixpanel to track an event' do
      #   expect(AnalyticsEvent).to receive(:create).with(
      #     reportable_identity_id: push_rollup.user.reportable_identity.id,
      #     name: 'push-notification-received',
      #     data: {
      #       type: push_rollup.event
      #     },
      #     target: 'mixpanel',
      #     source: 'ignore'
      #   )
      #   subject.process
      # end
    end

    context 'unavailable response' do
      before do
        allow_any_instance_of(Expo::Receipt).to receive(:fetch).and_return({
                                                                             'data' => {}
                                                                           })
      end

      it 'enqueues a job retry' do
        Timecop.freeze do
          expect(PushNotifications::ReceiptCheckJob).to receive(:set).with(
            wait_until: 5.minutes.from_now
          ).and_call_original
          subject.process
        end
      end
    end
  end
end
