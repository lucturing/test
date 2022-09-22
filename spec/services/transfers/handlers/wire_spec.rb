require 'rails_helper'

RSpec.describe Transfers::Handlers::Wire do
  let(:account) { create :account }
  let(:goal) { create(:goal, account: account) }
  let(:counterparty) do
    create(:counterparty, :wire, account: account, creator: account.users.first)
  end
  let(:xfer) do
    create :transfer,
           :wire,
           to: counterparty,
           creator: account.users.first,
           account: account,
           amount_in_cents: 999_900,
           memo: 'Please apply to my cheese-related debts'
  end
  let(:subject) { described_class.new(transfer: xfer) }

  describe 'initialize' do
    it 'expects a transfer argument' do
      expect { described_class.new }.to raise_error ArgumentError
      expect { subject }.to_not raise_error
    end
  end

  describe '#process' do
    context 'transfer is valid' do
      let(:success_response) do
        Vault::Responses::TreasuryPrime.new(
          OpenStruct.new(
            status: 200,
            body: { id: 'good_treasury_id', status: 'pending' }.to_json
          )
        )
      end

      before do
        allow(account).to receive(:current_balance).and_return 1_000_000
      end

      it 'sends the wire to TP for processing' do
        expect(xfer.vault_client.wire_api).to receive(:create)
          .with(
            account_id: account.tp_id,
            amount_in_cents: xfer.amount_in_cents,
            counterparty_id: xfer.to.external_keys.first.token,
            idempotency_key: xfer.idempotency_key,
            instructions: xfer.memo
          )
          .and_return(success_response)
        subject.process
      end

      it 'sends the wire to TP with correct args for a subaccount' do
        xfer.update(from: goal)
        expect(xfer.vault_client.wire_api).to receive(:create)
          .with(
            account_id: goal.account.tp_id,
            amount_in_cents: xfer.amount_in_cents,
            counterparty_id: xfer.to.external_keys.first.token,
            idempotency_key: xfer.idempotency_key,
            instructions: xfer.memo
          )
          .and_return(success_response)
        subject.process
      end

      context 'with a successful repsonse' do
        before do
          allow(xfer.vault_client.wire_api).to receive(:create).and_return(
            success_response
          )
        end

        it 'updates the transfer' do
          expect { subject.process }.to(
            change { [xfer.status, xfer.processed_at, xfer.tp_id] }
              .from(['hold', nil, nil])
              .to(['pending', a_kind_of(Time), 'good_treasury_id'])
          )
        end
      end

      context 'with an idempotentcy repsonse' do
        before do
          allow(xfer.vault_client.wire_api).to receive(:create).and_return(
            Vault::Responses::TreasuryPrime.new(
              OpenStruct.new(status: 202, body: { id: nil }.to_json)
            )
          )
        end

        it 'notifies slack' do
          expect(SlackNotifier).to receive(:send).with(
            "[ZJC] Transfer ##{
              xfer.id
            } processing returned idempotency check. Please notify Kevin to reconcile.",
            eng: true
          )
          subject.process
        end
      end

      context 'with an error response' do
        before do
          allow(xfer.vault_client.wire_api).to receive(:create).and_return(
            Vault::Responses::TreasuryPrime.new(
              OpenStruct.new(status: 500, body: { id: nil })
            )
          )
        end

        it 'raises an error' do
          expect { subject.process }.to raise_error(
            Transfers::ProcessingError,
            'Wire could not be submitted - {:status=>500, :data=>nil}'
          )
        end
      end

      context 'with a timeout or other error' do
        before do
          allow(xfer.vault_client.wire_api).to receive(:create).and_return(
            Vault::Responses::TreasuryPrime.new(
              OpenStruct.new(status: nil, body: nil)
            )
          )
        end

        it 'raises a retryable error' do
          expect { subject.process }.to raise_error(
            Transfers::WillRetryProcessingError,
            'enqueue for retry'
          )
        end
      end
    end

    context 'transfer has insufficient funds' do
      before { allow(account).to receive(:current_balance).and_return 1_000 }

      it 'raises an error' do
        expect(xfer.vault_client.wire_api).to_not receive(:create)
        expect { subject.process }.to raise_error(
          Transfers::ProcessingError,
          "Cannot send wire Transfer #{xfer.id}; account does not have sufficient funds"
        )
      end
    end

    context 'transfer has already been processed' do
      before { xfer.update(processed_at: Time.current) }

      it 'raises an error' do
        expect(xfer.vault_client.wire_api).to_not receive(:create)
        expect { subject.process }.to raise_error(
          Transfers::ProcessingError,
          "Transfer #{xfer.id} has already been processed"
        )
      end
    end

    context 'counterparty is not registered in TP' do
      before do
        allow(account).to receive(:current_balance).and_return 1_000_000
        counterparty.external_keys.destroy_all
      end

      it 'raises an error' do
        expect(xfer.vault_client.wire_api).to_not receive(:create)
        expect { subject.process }.to raise_error(
          Transfers::ProcessingError,
          "Cannot send wire Transfer #{xfer.id} to Counterparty without external key"
        )
      end
    end

    context 'counterparty is not for a wire' do
      before do
        allow(account).to receive(:current_balance).and_return 1_000_000
        counterparty.update!(payment_method: 'ach')
      end

      it 'raises an error' do
        expect(xfer.vault_client.wire_api).to_not receive(:create)
        expect { subject.process }.to raise_error(
          Transfers::ProcessingError,
          "Cannot send wire Transfer #{xfer.id} to an ach Counterparty"
        )
      end
    end

    context 'from is not an account or subaccount' do
      before { xfer.update(from: counterparty) }

      it 'raises an error' do
        expect(xfer.vault_client.wire_api).to_not receive(:create)
        expect { subject.process }.to raise_error(
          Transfers::ProcessingError,
          "'from' must be an Account or Subaccount"
        )
      end
    end
  end
end
