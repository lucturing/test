require 'rails_helper'

RSpec.describe Fraud::SubmitClearanceFeedback,
               :include_vault_client,
               :mock_sardine do
  # disabled 1/5/2023
  # describe '#process' do
  #   let(:account) { create(:account) }
  #   let!(:hold_tx) { create :tran, :pending_card }
  #   let!(:cleared_tx) { create :tran, :posted_card }
  #   subject { described_class.new(tran_event: tran_event) }
  #   context 'with a hold TX event' do
  #     let(:tran_event) { hold_tx.tran_events.hold.first }
  #     it 'does not process the event' do
  #       expect(vault_client.sardine_feedback_api).to_not(
  #         receive(:card_tx_posted)
  #       )
  #       expect { subject.process }.to_not(
  #         change { hold_tx.tran_events.pluck(:sardine_synced_at) }
  #       )
  #     end
  #   end
  #   context 'with a release tran event' do
  #     let(:tran_event) { cleared_tx.tran_events.release.first }
  #     it 'processes the event' do
  #       expect(vault_client.sardine_feedback_api)
  #         .to(receive(:card_tx_posted))
  #         .with(
  #           params: {
  #             session_key: a_kind_of(String),
  #             user_id: a_kind_of(Integer),
  #             transaction_id: cleared_tx.external_trace_id,
  #             created_at: cleared_tx.created_at,
  #             tx_created_at: tran_event.created_at
  #           }
  #         )
  #       expect { subject.process }.to_not(
  #         change { hold_tx.tran_events.pluck(:sardine_synced_at) }
  #       )
  #     end
  #     context 'API failure' do
  #       let(:expected_sardine_feedback_response) do
  #         Vault::Responses::Sardine.new(
  #           OpenStruct.new({ status: 500, body: { oh: :no } })
  #         )
  #       end
  #       it 'creates an error log' do
  #         expect { subject.process }.to_not change {
  #                         tran_event.reload.sardine_synced_at
  #                       }
  #         expect(ErrorLog.last).to have_attributes(
  #           location: "#{described_class}#process",
  #           message:
  #             "Unable to submit TX ##{cleared_tx.id} data to Sardine API.",
  #           source: cleared_tx,
  #           data: {
  #             'oh' => 'no'
  #           }
  #         )
  #       end
  #     end
  #   end
  # end
end
