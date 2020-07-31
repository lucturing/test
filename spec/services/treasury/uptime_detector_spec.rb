require 'rails_helper'

RSpec.describe Treasury::UptimeDetector do
  describe 'RESOURCE' do
    it 'should return the expected value' do
      expect(Treasury::UptimeDetector::RESOURCE).to eq '/account'
    end
  end

  describe 'FEATURE' do
    it 'should return the expected value' do
      expect(Treasury::UptimeDetector::FEATURE).to eq 'tp_uptime'
    end
  end

  describe '.check' do
    # it 'should call to the TP api to see if its responding' do
    #   expect(described_class).to receive_message_chain(:client, :get).with(
    #     resource: Treasury::UptimeDetector::RESOURCE
    #   ).and_return true
    #   described_class.check
    # end

    # context 'when the TP API is up' do
    #   it 'should set the system feature to be `up`' do
    #     allow(Treasury::UptimeDetector).to receive_message_chain(
    #       :client,
    #       :get
    #     ).and_return OpenStruct.new
    #     expect(
    #       SystemFeature.get(feature: Treasury::UptimeDetector::FEATURE)
    #     ).to eq nil
    #     described_class.check
    #     expect(
    #       SystemFeature.get(feature: Treasury::UptimeDetector::FEATURE).value
    #     ).to eq 'up'
    #   end

    #   it 'should notify slack if the system feature was down and is now up' do
    #     SystemFeature.set(
    #       feature: Treasury::UptimeDetector::FEATURE, value: 'down'
    #     )
    #     allow(Treasury::UptimeDetector).to receive_message_chain(
    #       :client,
    #       :get
    #     ).and_return OpenStruct.new
    #     expect(SlackNotifier).to receive(:send).with(
    #       'RESOLVED: Treasury Prime API is UP',
    #       eng: true
    #     )
    #     described_class.check
    #   end

    #   it 'doesnt notify slack if the system feature was already up' do
    #     SystemFeature.set(
    #       feature: Treasury::UptimeDetector::FEATURE, value: 'up'
    #     )
    #     allow(Treasury::UptimeDetector).to receive_message_chain(
    #       :client,
    #       :get
    #     ).and_return OpenStruct.new
    #     expect(SlackNotifier).to_not receive(:send)
    #     described_class.check
    #   end
    # end

    # context 'when the TP API is down' do
    #   before do
    #     expect(Treasury::UptimeDetector).to receive_message_chain(
    #       :client,
    #       :get
    #     ).and_raise Net::ReadTimeout
    #   end

    #   it 'rescues a timeout and doesnt raise an exception' do
    #     expect { described_class.check }.to_not raise_error
    #   end

    #   it 'sets the system feature to down' do
    #     expect(
    #       SystemFeature.get(feature: Treasury::UptimeDetector::FEATURE)
    #     ).to eq nil
    #     described_class.check
    #     expect(
    #       SystemFeature.get(feature: Treasury::UptimeDetector::FEATURE).value
    #     ).to eq 'down'
    #   end

    #   it 'notifies slack when the api is down' do
    #     expect(SlackNotifier).to receive(:send).with(
    #       'DOWNTIME: Treasury Prime API is DOWN',
    #       eng: true
    #     )
    #     described_class.check
    #   end
    # end
  end
end
