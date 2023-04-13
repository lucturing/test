require 'rails_helper'

RSpec.describe Transfers::Handlers::InternalBook, :include_vault_client do
  let_it_be(:account) { create(:account, name: 'Mattress') }
  let_it_be(:user) { account.users.first }
  let_it_be(:partner) { account.users.last }
  let_it_be(:rel) { Relationship.create_couple(user: user, partner: partner) }
  let_it_be(:goal, reload: true) do
    create(:goal, creator: user, account: account, nickname: 'Cave')
  end
  let_it_be(:goal2, reload: true) do
    create(:goal, creator: user, account: account, nickname: 'House')
  end

  let_it_be(:g_to_a, reload: true) do
    create(
      :transfer,
      from: goal,
      to: account,
      creator: user,
      amount_in_cents: 10_000
    )
  end
  let_it_be(:a_to_g, reload: true) do
    create(
      :transfer,
      from: account,
      to: goal,
      creator: user,
      amount_in_cents: 10_000
    )
  end

  let_it_be(:g_to_g, reload: true) do
    create(
      :transfer,
      from: goal,
      to: goal2,
      creator: user,
      amount_in_cents: 10_000
    )
  end

  let(:subject) { described_class.new(transfer: g_to_a) }

  describe 'initialize' do
    it 'expects a transfer argument' do
      expect { described_class.new }.to raise_error ArgumentError
      expect { subject }.to_not raise_error
    end
  end

  describe '#validate_transfer' do
    context 'a goal to account transfer' do
      before do
        goal.ledger_items.create(
          credit_amount_in_cents: 50_000,
          ending_balance_in_cents: 50_000,
          source: create(:tran, account: account)
        )
      end

      it 'doesnt raise an error if the goal has sufficient funds and is eligible to transfer to the target' do
        expect { subject.validate_transfer }.to_not raise_error
      end

      it 'raises an error if the goal has insufficient funds' do
        goal.ledger_items.map(&:destroy)
        expect { subject.validate_transfer }.to raise_error(
          InsufficientGoalFundsError,
          'Cave balance is $0.00, and not enough for this transfer.'
        )
        expect(g_to_a.reload.error_message).to eq 'insufficient funds'
        expect(g_to_a.canceled_at).to_not eq nil
        expect(g_to_a.canceled_by_user).to eq false
      end

      it 'raises an error if the goal cant transfer to the account' do
        expect_any_instance_of(Goal).to receive(:can_zeta_book_transfer_to?)
          .with(account).and_return false

        expect { subject.validate_transfer }.to raise_error(
          FailedTransferError,
          "Goal #{goal.id} and Account #{account.id} cannot transfer"
        )
        expect(g_to_a.reload.error_message).to eq 'invalid transfer targets'
        expect(g_to_a.canceled_at).to_not eq nil
        expect(g_to_a.canceled_by_user).to eq false
      end
    end

    context 'a goal to goal transfer' do
      let(:subject) { described_class.new(transfer: g_to_g) }
      before do
        goal.ledger_items.create(
          credit_amount_in_cents: 50_000,
          ending_balance_in_cents: 50_000,
          source: create(:tran, account: account)
        )
      end

      it 'doesnt raise an error if the goal has sufficient funds and is eligible to transfer to the target' do
        expect { subject.validate_transfer }.to_not raise_error
      end

      it 'raises an error if the goal has insufficient funds' do
        goal.ledger_items.last.destroy
        expect { subject.validate_transfer }.to raise_error(
          InsufficientGoalFundsError,
          'Cave balance is $0.00, and not enough for this transfer.'
        )
      end

      it 'raises an error if the goal cant transfer to the target goal' do
        expect_any_instance_of(Goal).to receive(:can_zeta_book_transfer_to?)
          .with(goal2).and_return false
        expect { subject.validate_transfer }.to raise_error(
          FailedTransferError,
          "Goal #{goal.id} and Goal #{goal2.id} cannot transfer"
        )
      end
    end

    context 'an account to goal transfer' do
      let(:subject) { described_class.new(transfer: a_to_g) }

      it 'raises an error if the account has insufficient checking funds' do
        expect_any_instance_of(Account).to receive(
          :available_balance
        ).and_return 0
        expect { subject.validate_transfer }.to raise_error(
          InsufficientGoalFundsError,
          'Available to Spend balance is $0.00, and not enough for this transfer.'
        )
      end

      it 'raises an error if include_full_available_account_balance is true and the account has insufficient checking funds' do
        expect_any_instance_of(Account).to receive(
          :available_balance
        ).and_return 0
        a_to_g.update(include_full_available_account_balance: true)
        expect { subject.validate_transfer }.to raise_error(
          InsufficientGoalFundsError,
          'Available to Spend balance is $0.00, and not enough for this transfer.'
        )
      end

      it 'doesnt raise an error if the account has enough checking funds and is eligible to transfer to the target' do
        expect_any_instance_of(Accounts::Balance).to receive(
          :fetch
        ).and_return OpenStruct.new(
                                     current_balance: 200_000,
                                     available_balance: 200_000
                                   )
        expect { subject.validate_transfer }.to_not raise_error
      end

      it 'raises an error if the account cant transfer to the goal' do
        expect_any_instance_of(Accounts::Balance).to receive(
          :fetch
        ).and_return OpenStruct.new(
                                     current_balance: 200_000,
                                     available_balance: 200_000
                                   )
        expect_any_instance_of(Account).to receive(:can_zeta_book_transfer_to?)
          .with(goal).and_return false
        expect { subject.validate_transfer }.to raise_error(
          FailedTransferError,
          "Account #{account.id} and Goal #{goal.id} cannot transfer"
        )
      end
    end
  end

  describe '#process' do
    context 'an account to a goal transfer' do
      let(:subject) { described_class.new(transfer: a_to_g) }

      before do
        allow_any_instance_of(Accounts::Balance).to receive(:fetch).and_return(
          OpenStruct.new(current_balance: 200_000, available_balance: 200_000)
        )
      end

      it 'validates the transfer' do
        expect(subject).to receive(:validate_transfer)
        subject.process
      end

      it 'credits the amount expected to the goal' do
        expect(goal.balance_in_cents).to eq 0
        expect { subject.process }.to change(LedgerItem, :count).by(1)
        expect(goal.reload.balance_in_cents).to eq 10_000
      end

      it 'updates the transfer status to sent' do
        subject.process
        expect(a_to_g.reload.status).to eq 'sent'
      end

      it 'generates an activity event for the partner' do
        xfer = subject.process
        expect(
          ActivityEvent.where(event: Activity::Transfers::BookProcessed::EVENT)
            .count
        ).to eq 1

        evt = partner.activity_events.last
        expect(evt.event).to eq Activity::Transfers::BookProcessed::EVENT
        expect(evt.meta).to eq({ 'id' => xfer.id, 'async' => true })
      end
    end

    context 'a goal to an account transfer' do
      let(:subject) { described_class.new(transfer: g_to_a) }
      before do
        goal.ledger_items.create(
          credit_amount_in_cents: 50_000,
          ending_balance_in_cents: 50_000,
          source: create(:tran, account: account)
        )
      end

      it 'validates the transfer' do
        expect(subject).to receive(:validate_transfer)
        subject.process
      end

      it 'debits the expected amount from the goal' do
        expect(goal.balance_in_cents).to eq 50_000
        expect { subject.process }.to change(LedgerItem, :count).by(1)
        expect(goal.reload.balance_in_cents).to eq 40_000
      end
    end

    context 'a goal to a goal transfer' do
      let(:subject) { described_class.new(transfer: g_to_g) }
      before do
        goal.ledger_items.create(
          credit_amount_in_cents: 50_000,
          ending_balance_in_cents: 50_000,
          source: create(:tran, account: account)
        )
      end

      it 'validates the transfer' do
        expect(subject).to receive(:validate_transfer)
        subject.process
      end

      it 'debits the expected amount from the goal and credits to the target goal' do
        expect(goal.balance_in_cents).to eq 50_000
        expect(goal2.balance_in_cents).to eq 0
        expect { subject.process }.to change(LedgerItem, :count).by(2)
        expect(goal.reload.balance_in_cents).to eq 40_000
        expect(goal2.reload.balance_in_cents).to eq 10_000
      end
    end

    context 'mulitple disbursements' do
      let_it_be(:from_goal) do
        create(
          :goal,
          creator: user,
          account: account,
          nickname: 'rainy day fund',
          balance_in_cents: 100_00
        )
      end

      let_it_be(:to_goal_uno) do
        create(:goal, creator: user, account: account, nickname: 'bacon')
      end

      let_it_be(:to_goal_dos) do
        create(:goal, creator: user, account: account, nickname: 'eggs')
      end

      let_it_be(:transfer) do
        create(
          :transfer,
          creator: user,
          from: from_goal,
          to: to_goal_uno,
          amount_in_cents: 100_00
        )
      end

      let_it_be(:tx) do
        create(:tran, amount_in_cents: 100_00, transfer: transfer)
      end

      let_it_be(:disbursement_uno) do
        tx.transfer.disbursements.create(
          creator: user,
          effects: [{ to_id: to_goal_uno.id, amount_in_cents: 50_00 }]
        )
      end

      let_it_be(:disbursement_dos) do
        tx.transfer.disbursements.create(
          creator: user,
          effects: [{ to_id: to_goal_dos.id, amount_in_cents: 50_00 }]
        )
      end

      let(:subject) { described_class.new(transfer: transfer) }
      it 'validates the transfer' do
        expect(subject).to receive(:validate_transfer)
        subject.process
      end

      it 'calls Transfers::Disbursers::General to handle the disbursements' do
        tx = subject.create_from_tran
        tx.amount_in_cents = tx.amount_in_cents.abs
        expect(subject.from_tx).to receive(:dup).and_return tx

        expect(Transfers::Disbursers::General).to receive(:new)
          .with(tx: tx)
          .and_call_original
        subject.process
      end
    end
  end

  describe '#from_has_funds' do
    context 'where from is an account' do
      let(:subject) { described_class.new(transfer: a_to_g) }

      it 'returns true if the account has enough funds' do
        allow_any_instance_of(Accounts::Balance).to receive(
          :fetch
        ).and_return OpenStruct.new(
                                     current_balance: 200_000,
                                     available_balance: 200_000
                                   )
        expect(subject.from_has_funds).to eq true
      end

      it 'returns false if the account doesnt have enough funds' do
        allow_any_instance_of(Accounts::Balance).to receive(
          :fetch
        ).and_return OpenStruct.new(current_balance: 0, available_balance: 0)
        expect(subject.from_has_funds).to eq false
      end

      it 'returns false if the account has enough funds, but not because of bill reserve' do
        allow_any_instance_of(Accounts::Balance).to receive(:fetch).and_return(
          OpenStruct.new(current_balance: 200_000, available_balance: 200_000)
        )
        allow_any_instance_of(Accounts::BalancePresenter).to receive(
          :available_checking_balance
        ).and_return 1
        expect(subject.from_has_funds).to eq false
      end
    end

    context 'where from is a goal' do
      it 'returns true if the goal has enough funds' do
        expect_any_instance_of(Goal).to receive(
          :balance_in_cents
        ).and_return 20_000
        expect(subject.from_has_funds).to eq true
      end

      it 'returns false if the goal doesnt have enough funds' do
        expect_any_instance_of(Goal).to receive(:balance_in_cents).and_return 0
        expect(subject.from_has_funds).to eq false
      end
    end
  end

  describe '#debit_from_subaccount' do
    let(:subject) { described_class.new(transfer: g_to_a) }

    before do
      goal.ledger_items.create(
        credit_amount_in_cents: 50_000,
        ending_balance_in_cents: 50_000,
        source: create(:tran, account: account)
      )
      subject.create_from_tran
      subject.create_to_tran
    end
    it 'creates a debit ledger item for the goal' do
      expect { subject.debit_from_subaccount }.to change(
        goal.ledger_items,
        :count
      ).by 1
      li = goal.ledger_items.last
      expect(li.debit_amount_in_cents).to eq g_to_a.amount_in_cents
      expect(li.source).to eq subject.from_tx
      expect(li.ending_balance_in_cents).to eq 40_000
    end

    it 'raises an error if the ledger item could not be created' do
      expect_any_instance_of(Goal).to receive_message_chain(
        :ledger_items,
        :create
      ).and_return LedgerItem.new
      expect { subject.debit_from_subaccount }.to raise_error(
        FailedTransferError,
        "Goal #{goal.id} was unable to be transferred from"
      )
    end

    it 'returns nil without adjusting the ledger if the from is not a Goal' do
      handler = described_class.new(transfer: a_to_g)
      expect { handler.debit_from_subaccount }.to_not change(LedgerItem, :count)
      expect(handler.debit_from_subaccount).to eq nil
    end
  end

  describe '#credit_to_subaccount' do
    let(:subject) { described_class.new(transfer: a_to_g) }

    before do
      allow_any_instance_of(Accounts::Balance).to receive(
        :fetch
      ).and_return OpenStruct.new(
                                   current_balance: 200_000,
                                   available_balance: 200_000
                                 )

      subject.create_from_tran
      subject.create_to_tran
    end

    it 'creates a credit ledger item for the goal' do
      expect { subject.credit_to_subaccount }.to change(
        goal.ledger_items,
        :count
      ).by 1
      li = goal.ledger_items.last
      expect(li.credit_amount_in_cents).to eq a_to_g.amount_in_cents
      expect(li.source).to eq subject.to_tx
      expect(li.ending_balance_in_cents).to eq 10_000
    end

    it 'raises an error if the ledger item could not be created' do
      expect_any_instance_of(Goal).to receive_message_chain(
        :ledger_items,
        :create
      ).and_return LedgerItem.new
      expect { subject.credit_to_subaccount }.to raise_error(
        FailedTransferError,
        "Goal #{goal.id} was unable to be transferred to"
      )
    end

    it 'returns nil without adjusting the ledger if the to is not a Goal' do
      handler = described_class.new(transfer: g_to_a)
      expect { handler.credit_to_subaccount }.to_not change(LedgerItem, :count)
      expect(handler.credit_to_subaccount).to eq nil
    end
  end

  describe '#create_from_tran' do
    context 'for a goal to goal transfer' do
      let(:subject) { described_class.new(transfer: g_to_g) }

      it 'creates a from transaction with expected values' do
        Timecop.freeze do
          subject.create_from_tran

          f = subject.from_tx
          expect(f.occurred_at.to_i).to eq Time.now.utc.to_i
          expect(f.processed_data_at.to_i).to eq Time.now.utc.to_i
          expect(f.transfer).to eq g_to_g
          expect(f.code).to eq 'book'
          expect(f.account).to eq account
          expect(f.owner).to eq g_to_g.creator
          expect(f.name).to eq 'moved $100.00 to House'
          expect(f.description).to eq 'moved $100.00 to House'
          expect(f.goal).to eq goal
          expect(f.amount_in_cents).to eq g_to_g.amount_in_cents * -1
        end
      end
    end

    context 'for an account to goal transfer' do
      let(:subject) { described_class.new(transfer: a_to_g) }

      it 'creates a from transaction with expected values' do
        Timecop.freeze do
          subject.create_to_tran
          subject.create_from_tran
          f = subject.from_tx
          expect(f.occurred_at.to_i).to eq Time.now.utc.to_i
          expect(f.processed_data_at.to_i).to eq Time.now.utc.to_i
          expect(f.transfer).to eq a_to_g
          expect(f.code).to eq 'book'
          expect(f.account).to eq account
          expect(f.owner).to eq a_to_g.creator
          expect(f.name).to eq 'moved $100.00 to Cave'
          expect(f.description).to eq 'moved $100.00 to Cave'
          expect(f.goal).to eq nil
          expect(f.amount_in_cents).to eq a_to_g.amount_in_cents * -1
        end
      end
    end

    context 'for a goal to account transfer' do
      let(:subject) { described_class.new(transfer: g_to_a) }

      it 'creates a from transaction with expected values' do
        Timecop.freeze do
          subject.create_to_tran
          subject.create_from_tran
          f = subject.from_tx
          expect(f.occurred_at.to_i).to eq Time.now.utc.to_i
          expect(f.processed_data_at.to_i).to eq Time.now.utc.to_i
          expect(f.transfer).to eq g_to_a
          expect(f.code).to eq 'book'
          expect(f.account).to eq account
          expect(f.owner).to eq g_to_a.creator
          expect(f.name).to eq 'moved $100.00 to Available to Spend'
          expect(f.description).to eq 'moved $100.00 to Available to Spend'
          expect(f.goal).to eq goal
          expect(f.amount_in_cents).to eq g_to_a.amount_in_cents * -1
        end
      end
    end
  end

  describe '#create_to_tran' do
    context 'for a goal to goal transfer' do
      let(:subject) { described_class.new(transfer: g_to_g) }

      it 'creates a to transaction with expected values' do
        Timecop.freeze do
          subject.create_to_tran
          t = subject.to_tx
          expect(t.occurred_at.to_i).to eq Time.now.utc.to_i
          expect(t.processed_data_at.to_i).to eq Time.now.utc.to_i
          expect(t.transfer).to eq g_to_g
          expect(t.code).to eq 'book'
          expect(t.account).to eq account
          expect(t.owner).to eq g_to_g.creator
          expect(t.name).to eq 'moved $100.00 to House'
          expect(t.description).to eq 'moved $100.00 to House'
          expect(t.goal).to eq goal2
          expect(t.amount_in_cents).to eq g_to_g.amount_in_cents
        end
      end
    end

    context 'for an account to goal transfer' do
      let(:subject) { described_class.new(transfer: a_to_g) }

      it 'creates a to transaction with expected values' do
        Timecop.freeze do
          subject.create_to_tran
          t = subject.to_tx
          expect(t.occurred_at.to_i).to eq Time.now.utc.to_i
          expect(t.processed_data_at.to_i).to eq Time.now.utc.to_i
          expect(t.transfer).to eq a_to_g
          expect(t.code).to eq 'book'
          expect(t.account).to eq account
          expect(t.owner).to eq a_to_g.creator
          expect(t.name).to eq 'moved $100.00 to Cave'
          expect(t.description).to eq 'moved $100.00 to Cave'
          expect(t.goal).to eq goal
          expect(t.amount_in_cents).to eq a_to_g.amount_in_cents
        end
      end
    end

    context 'for a goal to account transfer' do
      let(:subject) { described_class.new(transfer: g_to_a) }

      it 'creates a to transaction with expected values' do
        Timecop.freeze do
          subject.create_to_tran
          t = subject.to_tx
          expect(t.occurred_at.to_i).to eq Time.now.utc.to_i
          expect(t.processed_data_at.to_i).to eq Time.now.utc.to_i
          expect(t.transfer).to eq g_to_a
          expect(t.code).to eq 'book'
          expect(t.account).to eq account
          expect(t.owner).to eq g_to_a.creator
          expect(t.name).to eq 'moved $100.00 to Available to Spend'
          expect(t.description).to eq 'moved $100.00 to Available to Spend'
          expect(t.goal).to eq nil
          expect(t.amount_in_cents).to eq g_to_a.amount_in_cents
        end
      end
    end
  end
end
