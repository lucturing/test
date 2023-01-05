require 'rails_helper'

RSpec.describe Fraud::AssessTransactionRisk, :include_vault_client do
  describe '#process' do
    let(:account) { create(:account) }
    let!(:hold_tx) { create :tran, :pending_card }
    let!(:cleared_tx) { create :tran, :posted_card }

    subject { described_class.new(tran_event: tran_event) }

    # disabled 1/5/2023
    # context 'with a non-hold event' do
    #   let(:tran_event) { cleared_tx.tran_events.release.first }

    #   it 'does not process a non-card TX event' do
    #     expect { subject.process }.to_not(change { RiskDatum.count })
    #   end
    # end

    # context 'with a hold TX event', :mock_sardine do
    #   let(:tran_event) { hold_tx.tran_events.first }

    #   before do
    #     hold_tx.card_events.first.update(
    #       merchant: create(:merchant, mcc: '123')
    #     )
    #   end

    #   it 'creates a risk datum' do
    #     expect { subject.process }.to(change { RiskDatum.count }.by(1))
    #     expect(hold_tx.risk_datum.last).to have_attributes(
    #       source: hold_tx,
    #       result: expected_sardine_risk_response.data.to_h.as_json,
    #       system: 'sardine'
    #     )
    #   end

    #   context 'API failure' do
    #     let(:expected_sardine_risk_response) do
    #       Vault::Responses::Sardine.new(
    #         OpenStruct.new({ status: 500, body: { oh: :no } })
    #       )
    #     end

    #     it 'creates an error log' do
    #       expect { subject.process }.to_not change { hold_tx.risk_datum.count }

    #       expect(ErrorLog.last).to have_attributes(
    #         location: "#{described_class}#process",
    #         message:
    #           "Unable to retrieve risk assessment from Sardine API for TX ##{hold_tx.id}.",
    #         source: hold_tx,
    #         data: {
    #           'data' => {
    #             'oh' => 'no'
    #           },
    #           'status' => 500
    #         }
    #       )
    #     end
    #   end
    # end
  end
end
