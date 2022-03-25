require 'rails_helper'

RSpec.describe CardEvents::AssignToTransaction do
  describe '#process' do
    let(:trace_id) { SecureRandom.uuid }
    let!(:auth_card_event) do
      create :card_event,
             :auth_request,
             trace_id: trace_id,
             merchant: create(:merchant)
    end
    let!(:capture_card_event) do
      create :card_event, :auth_capture, trace_id: trace_id
    end
    let!(:other_card_event) do
      create :card_event, :auth_request, trace_id: SecureRandom.uuid
    end

    let(:tx) { create :tran, external_trace_id: trace_id }

    subject { described_class.new(tx: tx) }

    it 'assigns all card events with matching trace ID to the TX' do
      expect { subject.process }.to(
        change { tx.reload.card_events }
          .from([])
          .to(
            a_collection_containing_exactly(auth_card_event, capture_card_event)
          )
      )
    end

    it 'updates the transactions location' do
      expect { subject.process }.to change { tx.reload.merchant_location }
    end
  end
end
