require 'rails_helper'

RSpec.describe Transfers::Handlers::AstraCardToCard, :include_vault_client do
  let_it_be(:account) do
    create(
      :account,
      :with_limits,
      tp_id: '321cba',
      bank_client: 'fbo',
      last_available_balance: 1_000_00
    )
  end
  let_it_be(:user) { account.users.first }
  let_it_be(:partner) { account.users.second }

  let_it_be(:cp, reload: true) do
    create(
      :counterparty,
      :astra,
      creator: user,
      account: account,
      name: 'My Counterparty'
    )
  end

  let_it_be(:xfer, reload: true) do
    Transfer.create(
      from: cp,
      to: account,
      service: 'sameday',
      amount_in_cents: 100_00,
      process_on: Time.current,
      process_now: true,
      creator: user,
      idempotency_key: '123',
      account: account
    )
  end

  before do
    # allow_any_instance_of(HiddenTemple::AstraCardToCard).to receive(
    #   :online?
    # ).and_return false
  end

  let(:subject) { described_class.new(transfer: xfer) }

  describe '#new' do
    it 'expects a transfer to be provided' do
      expect { described_class.new }.to raise_error ArgumentError
      expect { subject }.to_not raise_error
    end
  end

  describe '#process' do
    context 'with a valid transfer and an account already set up to transfer with Astra' do
      before do
        user.update(
          astra_id: 'an_astra_user_id',
          astra_access_token: 'an_astra_access_token',
          astra_access_token_expires_at: 1.day.from_now
        )
        account
          .account_ownerships
          .find_by(user: user)
          .update(astra_id: 'an_astra_account_id')
      end

      it 'returns the transfer object' do
        r = subject.process
        expect(r.id).to eq xfer.id
      end

      it 'does not populate errors' do
        subject.process
        expect(subject.errors).to be_empty
      end

      it 'sends the correct information to Astra' do
        expect(vault_client.astra_routines_api).to receive(:create_card_to_card)
          .with(
          name: "Transfer ##{xfer.id}",
          amount: '100.00',
          source_id: cp.astra_id,
          destination_id: account.astra_debit_card_id_for(user: user), # virtual debt card internal cp id
          destination_user_id: user.astra_id,
          start_date: xfer.process_on,
          idempotency_key: xfer.idempotency_key,
          access_token: user.astra_access_token
        )
        subject.process
      end

      it 'makes a call to Hidden Temple to register the transfer if HT is online' do
        # ht = HiddenTemple::Ach.new(transfer: xfer)
        # expect(ht).to receive(:online?).and_return true
        # expect(ht).to receive(:create)
        # expect(HiddenTemple::Ach).to receive(:new).with(
        #   transfer: xfer
        # ).and_return ht
        # subject.process
      end
    end
  end
end
