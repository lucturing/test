require 'rails_helper'

RSpec.describe SlackNotifier do
  subject { SlackNotifier }

  describe '.enabled?' do
    it 'returns true when the ENV is set to enabled' do
      expect(ENV).to receive(:fetch).with("ENABLE_SLACK", 'false').and_return 'true'
      expect(subject.enabled?).to eq true
    end

    it 'returns true when the ENV is set to enabled' do
      expect(ENV).to receive(:fetch).with("ENABLE_SLACK", 'false').and_return 'false'
      expect(subject.enabled?).to eq false
    end
  end

  describe '.payload' do
    it 'returns a JSON string of an object' do
      expect(subject).to receive(:prepared_message).and_return ("hi")
      payload = subject.payload(message: 'hi')
      expect(payload).to be_a String
      parsed = JSON.parse(payload)
      expect(parsed.keys).to eq ['text']
      expect(parsed['text']).to eq 'hi'
    end
  end

  describe '.connection' do
    it 'returns the bot connection by default' do
      expect(ENV).to receive(:fetch).with('SLACK_BOT_WEBHOOK_URL', '').and_return 'http://localhost:3000'
      expect { subject.connection }.to_not raise_error
    end

    it 'returns the engineering connection when specified' do
      expect(ENV).to receive(:fetch).with('SLACK_ENG_WEBHOOK_URL', '').and_return 'http://localhost:3000'
      subject.connection(eng: true)
    end

    describe '.send' do
      it 'returns true if slack notification is disabled' do
        expect(subject).to receive(:enabled?).and_return false
        expect(subject).to_not receive(:connection)
        expect(subject.send('hi')).to eq true
      end

      it 'posts the message payload to the connection' do
        expect(subject).to receive(:enabled?).and_return true
        fake_connection = Faraday.new(url: 'http://localhost:3000')
        expect(subject).to receive(:connection).and_return(fake_connection)
        expect(subject).to receive(:prepared_message).with(message: 'hi').and_return('hi')
        expect(fake_connection).to receive(:post).with("", "{\"text\":\"hi\"}")
        subject.send('hi')
      end
    end
  end
end
