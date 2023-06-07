require 'rails_helper'

RSpec.describe DeferredTransfers::Processor do
  let(:from) { create(:account) }
  let(:personal_account) { create(:account, :individual, owners: [user]) }
  let(:user) { from.users.first }

  let(:obj) do
    create(:deferred_transfer, creator: user, from: from, trigger_object: user)
  end
  subject { described_class.new(deferred_transfer: obj) }

  describe '.process_personal_account_open' do
    context 'not async' do
      let(:run) do
        described_class.process_personal_account_open(
          account: personal_account,
          async: false
        )
      end
      it 'does nothing if the account is not individual' do
        personal_account.update(account_type: 'joint')
        expect(DeferredTransfers::Processor).to_not receive(:new)
        run
      end

      it 'stores the resolved object and runs the processor' do
        pro = DeferredTransfers::Processor.new(deferred_transfer: obj)
        expect(pro).to receive(:process)
        expect(DeferredTransfers::Processor).to receive(:new).with(
          deferred_transfer: obj
        ).and_return pro
        run
        expect(obj.reload.resolved_object).to eq(personal_account)
      end
    end

    context 'async' do
      let(:run) do
        described_class.process_personal_account_open(
          account: personal_account,
          async: true
        )
      end
      it 'stores the resolved object and enqueues the processor job' do
        expect(DeferredTransfers::ProcessorJob).to receive(:perform_later).with(
          id: obj.id
        )
        run
        expect(obj.reload.resolved_object).to eq(personal_account)
      end
    end
  end

  describe '#process' do
    let(:obj) do
      create(
        :deferred_transfer,
        creator: user,
        from: from,
        trigger_object: user,
        resolved_object: personal_account
      )
    end

    it 'creates and processes a transfer converting the deferred transfer' do
      expect(subject.transfer.persisted?).to eq false
      pro = Transfers::Processor.new(transfer: subject.transfer)
      expect(pro).to receive(:process)
      expect(Transfers::Processor).to receive(:new).with(
        transfer: subject.transfer
      ).and_return pro
      subject.process
      expect(subject.transfer.persisted?).to eq true
      expect(subject.transfer.from).to eq from
      expect(subject.transfer.to).to eq personal_account
      expect(subject.transfer.amount_in_cents).to eq obj.amount_in_cents
      expect(subject.transfer.source).to eq obj
    end
  end
end
