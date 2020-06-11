require 'rails_helper'

RSpec.describe Counterparties::AchUpdater do
  let(:counterparty) do
    create(
      :counterparty,
      creator: create(:user), plaid_access_token: '1234', linked: true
    )
  end
  let(:subject) { described_class.new(counterparty: counterparty) }

  describe '#new' do
    it 'requires an argument' do
      expect { described_class.new }.to raise_error ArgumentError
      expect { subject }.to_not raise_error
    end
  end

  describe '#counterparty_eligible?' do
    it 'returns true if totally eligible' do
      expect(subject.counterparty_eligible?).to eq true
    end

    it 'returns false if it already has a treasury prime id' do
      subject.counterparty.tp_id = '1234'
      expect(subject.counterparty_eligible?).to eq false
    end

    it 'returns false if its unlinked' do
      subject.counterparty.linked = false
      expect(subject.counterparty_eligible?).to eq false
    end
  end

  describe '#process' do
    it 'doesnt check ach data if its not eligible' do
      expect(subject).to receive(:counterparty_eligible?).and_return false
      expect(PlaidApi::Auth).to_not receive(:new)
      subject.process
    end

    it 'requests ach data if eligible and if present calls the enroller' do
      ach_data = { 'account' => '1234', 'routing' => '4321' }
      auth = PlaidApi::Auth.new
      expect(auth).to receive(:ach_data_for_counterparty).with(
        counterparty: counterparty
      ).and_return ach_data
      expect(PlaidApi::Auth).to receive(:new).and_return auth

      enroller =
        Counterparties::TpEnroller.new(
          counterparty: counterparty, ach_data: ach_data
        )
      expect(enroller).to receive(:process)
      expect(Counterparties::TpEnroller).to receive(:new).with(
        counterparty: counterparty, ach_data: ach_data
      ).and_return enroller
      subject.process
    end
  end
end
