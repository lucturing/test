require 'rails_helper'

RSpec.describe Transfers::Handlers::Check do
  let(:account) { create :account, last_current_balance: 10_020_00 }
  let(:goal) { create(:goal, account: account) }
  let(:counterparty) do
    create(
      :counterparty,
      :check,
      account: account,
      creator: account.users.first
    )
  end
  let(:xfer) do
    create :transfer,
           to: counterparty,
           from: account,
           creator: account.users.first,
           account: account,
           amount_in_cents: 9999_00,
           memo: 'KevAnnSiMo',
           notes: 'This is what happens if you mash up our names'
  end
  let(:subject) { described_class.new(transfer: xfer) }

  describe 'initialize' do
    it 'expects a transfer argument' do
      expect { described_class.new }.to raise_error ArgumentError
      expect { subject }.to_not raise_error
    end
  end

  describe '#process', :include_vault_client do
    context 'transfer is valid' do
      let(:success_response) do
        Vault::Responses::Generic.new(
          OpenStruct.new(
            status: 200,
            body: { id: 'good_treasury_id', status: 'pending' }.to_json
          )
        )
      end

      it 'sends the check to TP for processing' do
        expect(xfer.vault_client.check_api).to receive(:create)
          .with(
            params: {
              account_id: account.tp_id,
              amount: '9999.00',
              recipient: {
                name: counterparty.name_on_account,
                address: counterparty.address.to_hash
              },
              memo: xfer.memo,
              message: "#{xfer.notes}(#{xfer.idempotency_key.last(6)})"
            },
            idempotency_key: xfer.idempotency_key
          )
          .and_return(success_response)
        subject.process
      end

      it 'sends the check to TP with correct args for a subaccount' do
        xfer.update(from: goal)
        expect(xfer.vault_client.check_api).to receive(:create)
          .with(
            params: {
              account_id: account.tp_id,
              amount: '9999.00',
              recipient: {
                name: counterparty.name_on_account,
                address: counterparty.address.to_hash
              },
              memo: xfer.memo,
              message: "#{xfer.notes}(#{xfer.idempotency_key.last(6)})"
            },
            idempotency_key: xfer.idempotency_key
          )
          .and_return(success_response)
        subject.process
      end

      context 'with a successful repsonse' do
        before do
          allow(xfer.vault_client.check_api).to receive(:create).and_return(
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

      context 'with an idempotency response' do
        before do
          allow(xfer.vault_client.check_api).to receive(:create).and_return(
            Vault::Responses::Generic.new(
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
          allow(xfer.vault_client.check_api).to receive(:create).and_return(
            Vault::Responses::Generic.new(
              OpenStruct.new(status: 500, body: { id: nil })
            )
          )
        end

        it 'raises an error' do
          expect { subject.process }.to raise_error(
            Transfers::ProcessingError,
            'Check could not be submitted - {:status=>500, :data=>{:id=>nil}}'
          )
        end
      end

      context 'with a timeout or other error' do
        before do
          allow(xfer.vault_client.check_api).to receive(:create).and_return(
            Vault::Responses::Generic.new(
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

    context 'with a chargeable check' do
      let!(:fees_account) do
        create :internal_account, key: 'funding-book-mirror'
      end

      before do
        allow_any_instance_of(InternalAdjustments::Processor).to receive(
          :process
        ).and_return true
      end

      it 'charges the check issue fee' do
        expect { subject.process }.to change(InternalAdjustment, :count).by(1)
      end
    end

    context 'transfer has insufficient funds' do
      before { account.update(last_current_balance: 100_00) }

      it 'raises an error' do
        expect(xfer.vault_client.check_api).to_not receive(:create)
        expect { subject.process }.to raise_error(
          Transfers::ProcessingError,
          "Cannot send Check Transfer #{xfer.id}; account does not have sufficient funds"
        )
      end
    end

    context 'transfer has already been processed' do
      before { xfer.update(processed_at: Time.current) }

      it 'raises an error' do
        expect(xfer.vault_client.check_api).to_not receive(:create)
        expect { subject.process }.to raise_error(
          Transfers::ProcessingError,
          "Transfer #{xfer.id} has already been processed"
        )
      end
    end

    context 'counterparty is not for a check' do
      let(:counterparty) do
        create(
          :counterparty,
          :wire,
          account: account,
          creator: account.users.first
        )
      end

      it 'raises an error', :aggregate_failures do
        expect(xfer.vault_client.check_api).to_not receive(:create)
        expect { subject.process }.to raise_error(
          Transfers::ProcessingError,
          "Cannot send Check Transfer #{xfer.id} to wire Counterparty"
        )
      end
    end

    context 'from is not an account or subaccount' do
      before { xfer.update(from: counterparty) }

      it 'raises an error' do
        expect(xfer.vault_client.check_api).to_not receive(:create)
        expect { subject.process }.to raise_error(
          Transfers::ProcessingError,
          "'from' must be an Account or Subaccount"
        )
      end
    end
  end
end
