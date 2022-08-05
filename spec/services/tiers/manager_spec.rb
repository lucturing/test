require 'rails_helper'

RSpec.describe Tiers::Manager do
  let!(:account) { create(:account) }

  let(:opts) { {} }
  let(:tier) { 'direct_deposit' }
  let(:subject) { described_class.new(obj: account, tier: tier, opts: opts) }

  describe '#process' do
    it 'raises an exception if theres no qualifier object' do
      expect {
        described_class.new(obj: account, tier: 'fake').process
      }.to raise_error NotImplementedError
    end

    it 'runs the enabler if it qualifies' do
      expect(subject.enabler).to receive(:process)
      expect(subject.qualifier).to receive(:qualifies?).and_return true
      subject.process
    end

    it 'runs the disabler if it doesnt qualify' do
      expect(subject.disabler).to receive(:process)
      expect(subject.qualifier).to receive(:qualifies?).and_return false
      subject.process
    end
  end

  describe '#qualifier' do
    context 'for direct deposit tier' do
      it 'returns the correct qualifier' do
        q = Tiers::Qualifiers::DirectDeposit.new(obj: account)
        expect(Tiers::Qualifiers::DirectDeposit).to receive(:new).with(
          obj: account,
          opts: opts
        ).and_return q
        expect(subject.qualifier).to eq q
      end
    end
  end

  describe '#enabler' do
    context 'for direct deposit tier' do
      it 'returns the correct enabler' do
        q = Tiers::Enablers::DirectDeposit.new(obj: account)
        expect(Tiers::Enablers::DirectDeposit).to receive(:new).with(
          obj: account,
          opts: opts
        ).and_return q
        expect(subject.enabler).to eq q
      end
    end
  end

  describe '#disabler' do
    context 'for direct deposit tier' do
      it 'returns the correct qualifier' do
        q = Tiers::Disablers::DirectDeposit.new(obj: account)
        expect(Tiers::Disablers::DirectDeposit).to receive(:new).with(
          obj: account,
          opts: opts
        ).and_return q
        expect(subject.disabler).to eq q
      end
    end
  end
end
