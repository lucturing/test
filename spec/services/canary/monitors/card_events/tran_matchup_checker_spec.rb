require 'rails_helper'

RSpec.describe Canary::Monitors::CardEvents::TranMatchupChecker do
  let!(:account) { create(:account) }
  let!(:bad_card_event) do
    create(:card_event, :auth_request, created_at: 6.hours.ago)
  end
  let!(:good_card_event) do
    create(
      :card_event,
      :auth_request,
      created_at: 6.hours.ago,
      tran: create(:tran)
    )
  end
  let!(:ignored_card_event) do
    create(
      :card_event,
      :auth_request,
      created_at: 6.hours.ago,
      status: 'denied'
    )
  end
  let!(:ignored_card_event_2) do
    create(:card_event, :balance_inquiry, created_at: 6.hours.ago)
  end
  let!(:old_bad_card_event) do
    create(:card_event, :auth_request, created_at: 1.month.ago)
  end
  let!(:new_bad_card_event) do
    create(:card_event, :auth_request, created_at: 1.minute.ago)
  end

  describe 'process' do
    it 'creates an error log' do
      expect { subject.process }.to change { ErrorLog.count }.by(1)
      expect(ErrorLog.last).to have_attributes(
        message: 'Detected 1 eligible CardEvent(s) missing a transaction ID',
        data: {
          'ids' => [bad_card_event.id]
        }
      )
    end
  end
end
