require 'rails_helper'

RSpec.describe Fraud::SubmitCardTransaction, :include_vault_client do
  # disabled 1/5/2023
  # describe '#process', :mock_sardine do
  #   let(:account) { create(:account) }
  #   let!(:hold_tx) { create :tran, :pending_card }
  #   let!(:cleared_tx) { create :tran, :posted_card }
  #   let!(:dep_tx) { create :tran, :pending, amount_in_cents: 300 }
  #   it 'calls the right service for unsynced hold tran events' do
  #     expect(Fraud::AssessTransactionRisk).to receive(:new)
  #       .with(tran_event: hold_tx.tran_events.first)
  #       .and_call_original
  #     described_class.new(tx: hold_tx).process
  #   end
  #   it 'calls the right service for unsynced hold & release tran events' do
  #     expect(Fraud::AssessTransactionRisk).to receive(:new)
  #       .with(tran_event: cleared_tx.tran_events.first)
  #       .and_call_original
  #     expect(Fraud::SubmitClearanceFeedback).to receive(:new)
  #       .with(tran_event: cleared_tx.tran_events.last)
  #       .and_call_original
  #     described_class.new(tx: cleared_tx).process
  #   end
  #   it 'calls no service for withdrawal tran events' do
  #     expect(Fraud::AssessTransactionRisk).to_not receive(:new)
  #     expect(Fraud::SubmitClearanceFeedback).to_not receive(:new)
  #     described_class.new(tx: dep_tx).process
  #   end
  #   context 'events already synced' do
  #     before do
  #       cleared_tx.tran_events.hold.first.update(
  #         sardine_synced_at: Time.current
  #       )
  #     end
  #     it 'only calls services for unsynced event' do
  #       expect(Fraud::AssessTransactionRisk).to_not receive(:new)
  #       expect(Fraud::SubmitClearanceFeedback).to receive(:new)
  #         .with(tran_event: cleared_tx.tran_events.last)
  #         .and_call_original
  #       described_class.new(tx: cleared_tx).process
  #     end
  #   end
  # end
end
