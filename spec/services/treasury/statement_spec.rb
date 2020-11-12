require 'rails_helper'

RSpec.describe Treasury::Statement do
  let(:account) { create(:account, tp_id: 1234) }
  let(:subject) { described_class.new(account: account) }

  describe '#resource' do
    it 'returns the expected string' do
      expect(subject.resource).to eq '/account/1234/statement'
    end
  end

  describe '#retrieve' do
    it 'expects a date' do
      expect { subject.retrieve }.to raise_error ArgumentError
    end

    it 'makes a client request for the expected date' do
      expect(subject.client).to receive(:get).with(
        resource: "/account/1234/statement?date=#{Date.today.strftime('%Y-%m')}"
      )
      subject.retrieve(date: Time.now.utc)
    end
  end
end
