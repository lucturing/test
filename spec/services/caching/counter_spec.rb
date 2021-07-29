require 'rails_helper'

RSpec.describe Caching::Counter do
  let(:record) { create :user }
  let(:storage) { class_double('Caching::RedisStore', new: mock_cache) }
  let(:mock_cache) { instance_double('Caching::RedisStore') }

  subject { described_class.new(record, storage: storage) }

  describe 'initialization' do
    it 'uses the expected key' do
      expect(storage).to receive(:new).with(
        "Caching::Counter.#{record.class.name}.#{record.id}.default"
      )
      described_class.new(record, storage: storage)
    end

    it 'uses the expected key when provided a scope' do
      expect(storage).to receive(:new).with(
        "Caching::Counter.#{record.class.name}.#{record.id}.chicken_nuggets_consumed"
      )
      described_class.new(
        record,
        scope: 'chicken_nuggets_consumed',
        storage: storage
      )
    end
  end

  describe '#count' do
    it 'defaults to 0' do
      expect(mock_cache).to receive(:fetch) do |&block|
        expect(block.call).to eq 0
        0
      end

      expect(subject.count).to eq 0
    end

    it 'returns cache value if present' do
      expect(mock_cache).to receive(:fetch) do |&block|
        expect(block.call).to eq 0
        0
      end.and_return '5'

      expect(subject.count).to eq 5
    end
  end

  describe '#increment!' do
    it 'writes the expected value to the cache' do
      expect(mock_cache).to receive(:fetch).and_return('0', '1')
      expect(mock_cache).to receive(:write).with(1).and_return 'ok'
      expect(subject.increment!).to eq 1
    end
  end

  describe '#reset!' do
    it 'asks cache to delete key' do
      expect(mock_cache).to receive(:delete).and_return(true)
      expect(mock_cache).to receive(:fetch).and_return '0'
      expect(subject.reset!).to eq 0
    end
  end
end
