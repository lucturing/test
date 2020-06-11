require 'rails_helper'

RSpec.describe PlaidApi::WebhookHandler do
  let(:plaid_webhook_id) { '1234' }
  let!(:counterparty) do
    create(
      :counterparty,
      plaid_webhook_id: plaid_webhook_id, creator: create(:user)
    )
  end
  let(:webhook_code) { 'AUTOMATICALLY_VERIFIED' }
  let(:webhook_type) { 'AUTH' }
  let(:params) do
    {
      item_id: plaid_webhook_id,
      webhook_code: webhook_code,
      webhook_type: webhook_type
    }
  end

  let(:webhook_record) { create(:webhook_record, params: params) }

  let(:subject) { described_class.new(record: webhook_record) }

  describe '#new' do
    it 'expects a record argument' do
      expect { described_class.new }.to raise_error ArgumentError
    end
  end

  describe '#counterparty' do
    it 'finds the counterparty record based on the provided item_id' do
      expect(subject.counterparty).to eq counterparty
    end

    it 'returns nil if it cant be found' do
      counterparty.destroy
      expect(subject.counterparty).to eq nil
    end
  end

  describe '#process' do
    it 'returns false if there is no counterparty' do
      counterparty.destroy
      expect(subject).to_not receive(:handle_auth_update)
      expect(subject.process).to eq false
    end

    context 'auth type' do
      let(:webhook_type) { 'AUTH' }

      it 'calls to handle the auth update if the type is AUTH' do
        expect(subject).to receive(:handle_auth_update)
        subject.process
      end
    end

    context 'item type' do
      let(:webhook_type) { 'ITEM' }

      it 'calls to handle the item update if the type is ITEM' do
        expect(subject).to receive(:handle_item_update)
        subject.process
      end
    end

    context 'unhandled type' do
      let(:webhook_type) { 'UNHANDLED' }

      it 'safely does nothing' do
        expect { subject.process }.to_not raise_error
      end
    end
  end

  describe '#handle_auth_update' do
    context 'verified' do
      let(:webhook_code) { 'AUTOMATICALLY_VERIFIED' }

      it 'enqueues the ACH Updater job if its been verified' do
        expect(Counterparties::AchUpdaterJob).to receive(:perform_later).with(
          counterparty_id: counterparty.id
        )
        subject.handle_auth_update
      end
    end

    context 'expired' do
      let(:webhook_code) { 'VERIFICATION_EXPIRED' }

      it 'expires the counterparty' do
        expect(counterparty.plaid_verification_expired_at).to eq nil
        subject.handle_auth_update
        expect(counterparty.reload.plaid_verification_expired_at).to_not eq nil
      end
    end
  end

  describe '#handle_item_update' do
    let(:error_code) { 'ITEM_LOGIN_REQUIRED' }
    let(:webhook_code) { 'ERROR' }
    let(:params) do
      {
        item_id: plaid_webhook_id,
        webhook_code: webhook_code,
        webhook_type: webhook_type,
        error: { error_code: error_code }
      }
    end

    %w[
      ITEM_LOGIN_REQUIRED
      INSTITUTION_NOT_RESPONDING
      NO_ACCOUNTS
      MFA_NOT_SUPPORTED
    ].map do |code|
      context "#{code}" do
        let(:error_code) { code }

        it 'marks the counterparty as unlinked' do
          expect(counterparty.linked).to eq true
          subject.handle_item_update
          expect(counterparty.reload.linked).to eq false
        end
      end
    end

    context 'ITEM_NOT_SUPPORTED' do
      let(:error_code) { 'ITEM_NOT_SUPPORTED' }

      it 'unlinks and deletes the counterparty' do
        expect(counterparty.linked).to eq true
        expect(counterparty.deleted_at).to eq nil
        subject.handle_item_update
        expect(counterparty.reload.linked).to eq false
        expect(counterparty.deleted_at).to_not eq nil
      end
    end
  end
end
