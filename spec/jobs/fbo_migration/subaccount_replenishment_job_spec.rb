require 'rails_helper'

RSpec.describe FboMigration::SubaccountReplenishmentJob,
               :include_vault_client,
               type: :job do
  include ActiveJob::TestHelper
  let(:handler) do
    instance_double(
      'FboMigration::FundsTransferCompletionHandler',
      process: true
    )
  end
  let!(:user) { create :user, :with_partner }
  let!(:miser_account) { create :account, :miser, owners: [user, user.partner] }
  let!(:fbo_account) do
    create :account,
           :fbo,
           owners: [user, user.partner],
           migrated_from: miser_account,
           funding_transfer_completed: funding_transfer_completed
  end
  let(:tx) { create(:tran, account: fbo_account, amount_in_cents: 1000) }
  let!(:funding_transfer) do
    create :transfer,
           creator: user,
           account: miser_account,
           to: fbo_account,
           from: miser_account,
           amount_in_cents: 1000
  end

  before { fbo_account.update!(funding_transfer: funding_transfer) }

  context 'funding transfer incomplete; account balance sufficient' do
    let(:funding_transfer_completed) { false }
    let(:tp_account_balance) { 1000 }

    it 'does not retry' do
      expect(described_class).to_not receive(:set)

      subject.perform(tx_id: tx.id)
    end

    it 'calls the funds transfer completion handler' do
      expect(FboMigration::FundsTransferCompletionHandler).to receive(:new)
        .with(tx: tx)
        .and_return(handler)

      subject.perform(tx_id: tx.id)
    end

    context 'retry_later is false' do
      it 'calls the funds transfer completion handler' do
        expect(FboMigration::FundsTransferCompletionHandler).to receive(:new)
          .with(tx: tx)
          .and_return(handler)

        subject.perform(tx_id: tx.id, retry_later: false)
      end
    end
  end

  context 'funding transfer incomplete; account balance insufficient' do
    let(:job_double) { class_double(described_class.name) }
    let(:funding_transfer_completed) { false }
    let(:tp_account_balance) { 0 }

    it 'retries' do
      expect(described_class).to receive(:set)
        .with(wait: 5.minutes)
        .and_return(job_double)
      expect(job_double).to receive(:perform_later).with(
        tx_id: tx.id,
        retry_later: false
      )

      subject.perform(tx_id: tx.id)
    end

    it 'does not call the funds transfer completion handler' do
      expect(FboMigration::FundsTransferCompletionHandler).to_not receive(:new)
      subject.perform(tx_id: tx.id)
    end

    context 'retry_later is false' do
      it 'calls the funds transfer completion handler' do
        expect(FboMigration::FundsTransferCompletionHandler).to receive(:new)
          .with(tx: tx)
          .and_return(handler)

        subject.perform(tx_id: tx.id, retry_later: false)
      end
    end
  end

  context 'funding transfer complete; account balance sufficient' do
    let(:job_double) { class_double(described_class.name) }
    let(:funding_transfer_completed) { true }
    let(:tp_account_balance) { 1000 }

    it 'does not retry' do
      expect(described_class).to_not receive(:set)
      subject.perform(tx_id: tx.id)
    end

    it 'does not call the funds transfer completion handler' do
      expect(FboMigration::FundsTransferCompletionHandler).to_not receive(:new)
      subject.perform(tx_id: tx.id)
    end

    context 'retry_later is false' do
      it 'does not call the funds transfer completion handler' do
        expect(FboMigration::FundsTransferCompletionHandler).to_not(
          receive(:new)
        )
        subject.perform(tx_id: tx.id, retry_later: false)
      end
    end
  end

  context 'funding transfer nil' do
    let(:job_double) { class_double(described_class.name) }
    let(:funding_transfer_completed) { false }
    let(:funding_transfer) { nil }
    let(:tp_account_balance) { 1000 }

    it 'does not retry' do
      expect(described_class).to_not receive(:set)
      subject.perform(tx_id: tx.id)
    end

    it 'does not call the funds transfer completion handler' do
      expect(FboMigration::FundsTransferCompletionHandler).to_not receive(:new)
      subject.perform(tx_id: tx.id)
    end

    context 'retry_later is false' do
      it 'does not call the funds transfer completion handler' do
        expect(FboMigration::FundsTransferCompletionHandler).to_not(
          receive(:new)
        )
        subject.perform(tx_id: tx.id, retry_later: false)
      end
    end
  end
end
