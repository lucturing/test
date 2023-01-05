require 'rails_helper'

RSpec.describe Fraud::SubmitTransferFeedback, :include_vault_client do
  # disabled 1/5/2023
  # describe '#process' do
  #   let(:account) { create(:account) }
  #   let(:xfer) do
  #     create :transfer,
  #            to: account,
  #            from: create(:counterparty, :ach),
  #            amount_in_cents: 10_000,
  #            creator: create(:user)
  #   end
  #   it 'sends the correct information to the API', :mock_sardine do
  #     expect(vault_client.sardine_feedback_api).to receive(:transfer_posted)
  #       .with(
  #         params: {
  #           session_key: a_valid_uuid,
  #           user_id: xfer.creator.id,
  #           transaction_id: xfer.id,
  #           created_at: xfer.created_at,
  #           tx_created_at: xfer.updated_at,
  #           r_code: nil
  #         }
  #       )
  #       .and_return(expected_sardine_feedback_response)
  #     described_class.new(transfer: xfer).process
  #   end
  #   context 'chargeback' do
  #     before { xfer.update(tp_error: 'R01') }
  #     it 'sends the correct information to the API', :mock_sardine do
  #       expect(vault_client.sardine_feedback_api).to receive(
  #           :transfer_chargeback
  #         )
  #         .with(
  #           params: {
  #             session_key: a_valid_uuid,
  #             user_id: xfer.creator.id,
  #             transaction_id: xfer.id,
  #             created_at: xfer.created_at,
  #             tx_created_at: xfer.updated_at,
  #             r_code: 'R01'
  #           }
  #         )
  #         .and_return(expected_sardine_feedback_response)
  #       described_class.new(transfer: xfer, chargeback: true).process
  #     end
  #   end
  # end
end
