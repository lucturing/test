require 'rails_helper'

RSpec.describe Transfers::Handlers::InternalAch, :include_vault_client do
  let(:user) { create :user }
  let(:from) do
    create(:account, :miser, name: 'DDA', tp_id: 'acct_1', owners: [user])
  end
  let(:to) do
    create(:account, :fbo, name: 'FBO', tp_id: 'acct_2', owners: [user])
  end

  let(:xfer) do
    create(
      :transfer,
      from: from,
      to: to,
      creator: user,
      amount_in_cents: 10_000,
      process_on: Date.current,
      service: 'sameday'
    )
  end

  let(:subject) { described_class.new(transfer: xfer) }
  let!(:internal_counterparty) do
    to.internal_counterparty =
      create(:counterparty, context: :internal, account: to)
  end

  before { to.reload }

  describe 'initialize' do
    it 'expects a transfer argument' do
      expect { described_class.new }.to raise_error ArgumentError
      expect { subject }.to_not raise_error
    end
  end

  describe '#process' do
    context 'a succcessful transfer' do
      it 'creates the ach via vault' do
        expect(
          internal_counterparty.external_keys.miser.first.token
        ).to_not eq nil

        expect(xfer.vault_client.ach_api).to receive(:create).with(
          idempotency_key: xfer.idempotency_key,
          params: {
            account_id: from.external_id,
            counterparty_id:
              internal_counterparty.external_keys.miser.first.token,
            amount: '100.00',
            direction: 'credit',
            sec_code: Transfer::DEFAULT_SEC_CODE,
            service: 'sameday'
          }
        ).and_return ach_get_response

        subject.process

        expect(xfer.reload.status).to eq 'pending'
        expect(xfer.tp_id).to eq 'good_treasury_id'
      end
    end

    context 'transfer has already been processed' do
      before { xfer.update(processed_at: Time.current) }

      it 'raises an error' do
        expect { subject.process }.to raise_error(
          Transfers::ProcessingError,
          "Transfer #{xfer.id} has already been processed"
        )
      end
    end

    context 'transfer is not an internal ACH' do
      let(:xfer) do
        create(
          :transfer,
          from: from,
          to: create(:counterparty),
          creator: user,
          amount_in_cents: 10_000,
          process_on: Date.current
        )
      end

      it 'raises an error' do
        expect { subject.process }.to raise_error(
          Transfers::ProcessingError,
          "Transfer #{xfer.id} is not an internal ach"
        )
      end
    end

    context 'internal counterparty cannot be created for destination account' do
      before do
        to.internal_counterparty.destroy
        to.reload
      end

      it 'raises an error' do
        expect { subject.process }.to raise_error(
          Transfers::ProcessingError,
          "no internal counterparty exists for destination account #{to.id}"
        )
      end
    end

    context 'the user cant transfer between both accounts' do
      before { from.account_ownerships.destroy_all }

      it 'raises an error' do
        expect { subject.process }.to raise_error(
          Transfers::ProcessingError,
          'transfer creator does not have permission to transfer between those accounts'
        )
        expect(
          xfer.reload.error_message
        ).to eq 'transfer creator does not have permission to transfer between those accounts'
        expect(xfer.canceled_at).to_not eq nil
        expect(xfer.canceled_by_user).to eq false
      end
    end
  end
end
