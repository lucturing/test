require 'rails_helper'

RSpec.describe CardEvents::TranEventMatcher do
  let!(:solo_tran_event) do
    create(:tran_event, :withdrawal, amount_in_cents: 30_00)
  end
  let(:trace_id) { SecureRandom.uuid }
  let!(:hold_te) do
    create(:tran_event, :hold, amount_in_cents: -30_00, trace_id: trace_id)
  end
  let!(:hold_release_te) do
    create(:tran_event, :release, amount_in_cents: 30_00, trace_id: trace_id)
  end
  let!(:withdrawal_te) do
    create(
      :tran_event,
      :withdrawal,
      amount_in_cents: -30_50,
      trace_id: trace_id
    )
  end
  let!(:dep_te) do
    create(
      :tran_event,
      :deposit,
      amount_in_cents: 30_50,
      trace_id: 'a-different-trace'
    )
  end

  describe '#matched_tran_event' do
    subject { described_class.new(card_event).matched_tran_event }

    context 'when given a card event for an auth tx event' do
      let(:card_event) do
        create :card_event,
               :auth_request,
               amount_in_cents: -30_00,
               trace_id: trace_id
      end

      it 'returns the correct tran event' do
        expect(subject).to eq hold_te
      end
    end

    context 'when given a card event for a withdrawal clearance tx event' do
      let(:card_event) do
        create :card_event,
               :auth_capture,
               amount_in_cents: -30_50,
               trace_id: trace_id
      end

      it 'returns the correct tran event' do
        expect(subject).to eq withdrawal_te
      end
    end

    context 'when given a card event for a deposit clearance tx event' do
      let(:card_event) do
        create :card_event,
               :auth_capture,
               amount_in_cents: 30_50,
               trace_id: 'a-different-trace'
      end

      it 'returns the correct tran event' do
        expect(subject).to eq dep_te
      end
    end

    context 'when given a card event for an auth hold + clearance' do
      let(:card_event) do
        create :card_event,
               :auth_clear,
               amount_in_cents: -30_50,
               trace_id: trace_id
      end

      it 'returns the correct tran event' do
        expect(subject).to eq withdrawal_te
      end
    end
  end
end
