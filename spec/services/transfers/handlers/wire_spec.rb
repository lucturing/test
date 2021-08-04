require 'rails_helper'

RSpec.describe Transfers::Handlers::Wire do
  let(:account) { create :account }
  let(:xfer) do
    create :transfer,
           :wire,
           creator: account.users.first,
           account: account,
           amount_in_cents: 999_900
  end
  let(:counterparty) { xfer.to }
  let(:subject) { described_class.new(transfer: xfer) }

  describe 'initialize' do
    it 'expects a transfer argument' do
      expect { described_class.new }.to raise_error ArgumentError
      expect { subject }.to_not raise_error
    end
  end

  describe '#process' do
    context 'transfer is valid' do
      before do
        allow(account).to receive(:current_balance).and_return 1_000_000
      end

      it 'sends the wire to TP for processing' do
        expect(xfer.vault_client.wire_api).to receive(:create).with(
          account_id: account.tp_id,
          amount_in_cents: xfer.amount_in_cents,
          counterparty_id: xfer.to.external_keys.first.token,
          idempotency_key: xfer.idempotency_key
        )
        subject.process
      end
    end

    context 'transfer is invalid' do
      before { allow(account).to receive(:current_balance).and_return 1_000 }

      it 'does not send to TP' do
        expect(xfer.vault_client.wire_api).to_not receive(:create)
        expect(subject.process).to be false
      end
    end

    context 'transfer has already been processed' do
      before { xfer.update(processed_at: Time.current) }

      it 'raises an error' do
        expect { subject.process }.to raise_error(
          Transfers::ProcessingError,
          "#{xfer.id} has already been processed"
        )
      end
    end
  end

  describe '#valid?' do
    context 'account does not have enough to cover transfer amount' do
      before { allow(account).to receive(:current_balance).and_return 1_000 }

      it 'is not valid' do
        expect(subject.valid?).to be false
      end
    end

    context 'counterparty is not registered in TP' do
      before do
        allow(account).to receive(:current_balance).and_return 1_000_000
        counterparty.external_keys.destroy_all
      end

      it 'is not valid' do
        expect(subject.valid?).to be false
      end
    end

    context 'counterparty is not for a wire' do
      before do
        allow(account).to receive(:current_balance).and_return 1_000_000
        counterparty.update!(payment_method: 'ach')
      end

      it 'is not valid' do
        expect(subject.valid?).to be false
      end
    end
  end
end
