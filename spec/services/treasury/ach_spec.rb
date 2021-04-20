require 'rails_helper'

RSpec.describe Treasury::Ach do
  describe '.next_standard_time' do
    it 'returns the expected next window' do
      expected = Time.parse('2020-07-10 12:45:00 PST')
      Timecop.freeze(expected - 5.hours) do
        expect(described_class.next_standard_time).to eq expected
      end
    end

    it 'returns the correct window if today is sunday' do
      expected = Time.parse('2020-07-6 12:45:00 PST')
      Timecop.freeze(Time.parse('2020-07-5 12:45:00 PST')) do
        expect(described_class.next_standard_time).to eq expected
      end
    end

    it 'returns the correct window if today is saturday' do
      expected = Time.parse('2020-07-6 12:45:00 PST')
      Timecop.freeze(Time.parse('2020-07-4 12:45:00 PST')) do
        expect(described_class.next_standard_time).to eq expected
      end
    end

    it 'returns the correct window if today is friday at the same time as the window' do
      expected = Time.parse('2020-07-6 12:45:00 PST')
      Timecop.freeze(Time.parse('2020-07-3 12:45:00 PST')) do
        expect(described_class.next_standard_time).to eq expected
      end
    end

    it 'returns the correct window if today is friday after the window' do
      expected = Time.parse('2020-07-6 12:45:00 PST')
      Timecop.freeze(Time.parse('2020-07-3 14:00:00 PST')) do
        expect(described_class.next_standard_time).to eq expected
      end
    end

    it 'returns the correct window if today is friday before the window' do
      expected = Time.parse('2020-07-3 12:45:00 PST')
      Timecop.freeze(Time.parse('2020-07-3 08:00:00 PST')) do
        expect(described_class.next_standard_time).to eq expected
      end
    end

    it 'returns the correct window for Thursday Thanksgiving (Nov 26th) 2020' do
      expected = Time.parse('2020-11-27 12:45:00 PST')
      Timecop.freeze(Time.parse('2020-11-26 08:30:00 PST')) do
        expect(described_class.next_standard_time).to eq expected
      end
    end
  end

  let(:subject) { described_class.new }
  let(:ach) do
    OpenStruct.new(account: '12345', routing: '01234', account_type: 'checking')
  end

  describe '#create' do
    it 'calls the TP client and returns the expected response' do
      params = { foo: 'bar' }
      expect(subject.client).to receive(:post).with(
        resource: Treasury::Ach::RESOURCE, data: params, idempotency_key: '123'
      ).and_return Treasury::Response.new(OpenStruct.new(body: {}.to_json))
      expect(
        subject.create(params: params, idempotency_key: '123')
      ).to be_a Treasury::Response
    end
  end

  describe '#retrieve' do
    let(:id) { '1234' }
    it 'expects an id' do
      expect { subject.retrieve }.to raise_error ArgumentError
      allow(subject.client).to receive(:get).and_return OpenStruct.new(data: {})
      expect { subject.retrieve(id: id) }.to_not raise_error
    end

    it 'calls the TP client and returns the expected response' do
      params = { foo: 'bar' }
      expect(subject.client).to receive(:get).with(
        resource: "#{Treasury::Ach::RESOURCE}/1234"
      ).and_return Treasury::Response.new(
                                                                                  OpenStruct
                                                                                    .new(
                                                                                    body: {
                                                                                      foo:
                                                                                        'bar'
                                                                                    }.to_json
                                                                                  )
                                                                                )
      expect(subject.retrieve(id: '1234')).to eq OpenStruct.new(foo: 'bar')
    end
  end
end
