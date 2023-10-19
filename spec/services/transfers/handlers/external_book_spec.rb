require 'rails_helper'

RSpec.describe Transfers::Handlers::ExternalBook do
  let_it_be(:account) { create(:account, tp_id: 'abc123') }
  let_it_be(:account2) { create(:account, tp_id: '321cba') }
  let_it_be(:user) { account.users.first }
  let_it_be(:bill_reserve) do
    create(:bill_reserve, account: account, creator: user)
  end
  let_it_be(:goal) { create(:goal, account: account, creator: user) }
  let_it_be(:goal2) do
    create(:goal, account: account2, creator: account2.users.first)
  end

  let_it_be(:xfer) do
    create(
      :transfer,
      from: account,
      to: account2,
      creator: user,
      amount_in_cents: 1_00,
      process_on: Date.current
    )
  end

  let(:update_ownership) do
    account2.account_ownerships.create(user: user, role: 'owner')
  end

  let(:good_response) do
    Vault::Responses::Generic.new(
      OpenStruct.new(
        status: 200,
        body: { status: 'pending', id: 'book_1' }.to_json
      )
    )
  end

  let(:bad_response) do
    Vault::Responses::Generic.new(
      OpenStruct.new(
        status: 403,
        body: { error: 'The to account is closed' }.to_json
      )
    )
  end

  let(:ikey_response) do
    Vault::Responses::Generic.new(OpenStruct.new(status: 202, body: {}.to_json))
  end

  let(:server_error_response) do
    Vault::Responses::Generic.new(
      OpenStruct.new(
        status: 500,
        body: { error: 'Internal Server Error' }.to_json
      )
    )
  end

  let(:subject) { described_class.new(transfer: xfer) }

  describe 'initialize' do
    it 'expects a transfer argument' do
      expect { described_class.new }.to raise_error ArgumentError
      expect { subject }.to_not raise_error
    end
  end

  describe '#validate_permissions' do
    context 'when the transfer creator has permissions to both accounts' do
      before { update_ownership }

      context 'an account to account transfer' do
        it 'does not raise an error and cancel' do
          expect { subject.validate_permissions }.to_not raise_error
          expect(xfer.reload.canceled_at).to eq nil
        end
      end

      context 'an account to cross-account bill reserve transfer' do
        it 'does not raise an error and cancel' do
          xfer.update(to: bill_reserve)
          expect { subject.validate_permissions }.to_not raise_error
          expect(xfer.reload.canceled_at).to eq nil
        end
      end

      context 'a goal to cross-account transfer' do
        before { xfer.update(from: goal) }

        it 'does not raise an error and cancel' do
          expect { subject.validate_permissions }.to_not raise_error
          expect(xfer.reload.canceled_at).to eq nil
        end
      end

      context 'an account to cross-account goaltransfer' do
        before { xfer.update(to: goal2) }

        it 'does not raise an error and cancel' do
          expect { subject.validate_permissions }.to_not raise_error
          expect(xfer.reload.canceled_at).to eq nil
        end
      end

      context 'a goal to cross-account goal transfer' do
        before { xfer.update(from: goal, to: goal) }

        it 'does not raise an error and cancel' do
          expect { subject.validate_permissions }.to_not raise_error
          expect(xfer.reload.canceled_at).to eq nil
        end
      end
    end

    context 'when the transfer creator does not have permissions to both accounts' do
      it 'cancels the transfer and raises an error' do
        msg =
          'Transfer creator does not have permission to transfer between those accounts'
        expect { subject.validate_permissions }.to raise_error(
          Transfers::ProcessingError,
          msg
        )
        expect(xfer.reload.error_message).to eq msg
        expect(xfer.canceled_at).to_not eq nil
        expect(xfer.canceled_by_user).to eq false
      end

      it 'doesnt raise an error if the source ownership is overriden by an admin' do
        xfer.update(source_ownership_overrider: create(:admin))
        expect { subject.validate_permissions }.to_not raise_error
        expect(xfer.reload.canceled_at).to eq nil
      end

      it 'raises an error even if from account belongs to a fellow team member' do
        xfer.update(
          from: create(:account, :individual, owners: [account.users.last]),
          to: account
        )
        msg =
          'Transfer creator does not have permission to transfer between those accounts'
        expect { subject.validate_permissions }.to raise_error(
          Transfers::ProcessingError,
          msg
        )
        expect(xfer.reload.error_message).to eq msg
        expect(xfer.canceled_at).to_not eq nil
        expect(xfer.canceled_by_user).to eq false
      end

      it 'doesnt raise an error if target account belongs to a fellow team member' do
        xfer.update(
          from: account,
          to: create(:account, :individual, owners: [account.users.last])
        )
        expect { subject.validate_permissions }.to_not raise_error
        expect(xfer.reload.canceled_at).to eq nil
      end
    end
  end

  describe '#from_account_id' do
    it 'returns the correct account id for an account' do
      expect(xfer.from).to be_a Account
      expect(subject.from_account_id).to eq account.tp_id
    end

    it 'returns the correct account id for an goal' do
      xfer.update(from: goal)
      expect(subject.from_account_id).to eq goal.account.tp_id
    end

    it 'returns the correct account id for a bill reserve' do
      xfer.update(from: bill_reserve)
      expect(subject.from_account_id).to eq bill_reserve.account.tp_id
    end
  end

  describe '#to_account_id' do
    it 'returns the correct account id for an account' do
      expect(xfer.to).to be_a Account
      expect(subject.to_account_id).to eq account2.tp_id
    end

    it 'returns the correct account id for an goal' do
      xfer.update(to: goal2)
      expect(subject.to_account_id).to eq goal2.account.tp_id
    end

    it 'returns the correct account id for a bill reserve' do
      xfer.update(to: bill_reserve)
      expect(subject.from_account_id).to eq bill_reserve.account.tp_id
    end
  end

  describe '#create_params' do
    it 'returns the expected params' do
      expect(subject.create_params).to eq (
           {
             from_account_id: account.tp_id,
             to_account_id: account2.tp_id,
             amount: '1.00',
             description: ''
           }
         )
    end
  end

  describe '#process' do
    context 'for a transfer that fails validations' do
      it 'does not talk to vault client' do
        expect(xfer.vault_client).to_not receive(:book_api)
        expect { subject.process }.to raise_error Transfers::ProcessingError
      end
    end

    context 'for a good transfer' do
      before do
        update_ownership
        account.update(last_available_balance: 50_000)
      end

      it 'validates the transfer' do
        expect(subject).to receive(:validate_transfer)
        expect(subject).to receive(:validate_permissions)
        allow(xfer.vault_client.book_api).to receive(
          :create
        ).and_return good_response
        subject.process
      end

      it 'handles the response' do
        expect(subject).to receive(:handle_response).with(good_response)
        expect(xfer.vault_client.book_api).to receive(
          :create
        ).and_return good_response
        subject.process
      end

      it 'creates the book via vault' do
        expect(xfer.vault_client.book_api).to receive(:create).with(
          idempotency_key: xfer.idempotency_key,
          params: subject.create_params
        ).and_return good_response
        subject.process
        expect(xfer.reload.status).to eq 'pending'
        expect(xfer.tp_id).to eq 'book_1'
      end
    end
  end

  describe '#handle_response' do
    context 'for a successful response' do
      it 'updates the transfer status' do
        expect { subject.handle_response(good_response) }.to_not raise_error
        expect(xfer.reload.status).to eq 'pending'
        expect(xfer.tp_id).to eq 'book_1'
        expect(xfer.processed_at).to_not eq nil
      end
    end

    context 'for a 202 response (idempotency fail)' do
      it 'notifies SRE and raises' do
        expect(Canary::Escalations::Sre).to receive(:notify)
        expect { subject.handle_response(ikey_response) }.to raise_error(
          Transfers::ProcessingError,
          'Book ikey could not be double processed.'
        )
      end
    end

    context 'for a 500 response (server error' do
      it 'records an error log and raises' do
        expect(ErrorLog).to receive(:create).and_call_original
        expect {
          subject.handle_response(server_error_response)
        }.to raise_error(
          Transfers::ProcessingError,
          'Book could not be processed'
        )
      end
    end

    context 'for a bad response' do
      it 'cancels the transfer if the account is closed' do
        expect {
          subject.handle_response(bad_response)
        }.to raise_error Transfers::ProcessingError
        expect(xfer.reload.cancelation_code).to eq Transfer::ACCOUNT_CLOSED_CODE
      end
    end
  end
end
