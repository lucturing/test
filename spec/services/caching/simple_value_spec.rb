require 'rails_helper'

RSpec.describe Caching::SimpleValue do
  let(:key) { 'test-key' }
  let(:expires_in) { nil }
  let(:subject) { described_class.new(key, expire_in: expires_in) }

  describe '#fetch_no_nil' do
    context 'when not cached' do
      let(:blk) { Proc.new { 1234 } }
      it 'calls the block and stores the value ' do
        expect(subject.cache.read).to eq nil
        expect(subject.fetch_no_nil(&blk)).to eq 1234
        expect(subject.cache.read).to eq '1234'
      end

      it 'does not store the value if the block returns nil' do
        expect(subject.cache.read).to eq nil
        subject.fetch_no_nil { nil }
        expect(subject.fetch_no_nil(&blk)).to eq 1234
        expect(subject.cache.read).to eq '1234'
      end

      it 'does not overwrite a value for nil' do
        subject.set(1234)
        expect(subject.cache.read).to eq '1234'
        subject.fetch_no_nil { nil }
        expect(subject.cache.read).to eq '1234'
      end
    end
  end
end
