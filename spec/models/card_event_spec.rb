# == Schema Information
#
# Table name: card_events
#
#  id                       :bigint           not null, primary key
#  amount_in_cents          :integer          not null
#  atm_network              :string
#  atm_network_fee_in_cents :integer
#  clean_name               :string
#  currency                 :string
#  decline_reason           :string
#  enriched_at              :datetime
#  external_created_at      :datetime
#  external_updated_at      :datetime
#  message_type             :string           not null
#  network                  :string
#  network_created_at       :datetime
#  owner_notified_at        :datetime
#  processor                :string
#  status                   :string           not null
#  created_at               :datetime         not null
#  updated_at               :datetime         not null
#  card_id                  :bigint           not null
#  external_bank_id         :string
#  external_card_id         :string           not null
#  external_id              :string           not null
#  external_org_id          :string
#  merchant_id              :integer
#  trace_id                 :string
#  tran_event_id            :bigint
#  tran_id                  :bigint
#
# Indexes
#
#  index_card_events_on_card_id        (card_id)
#  index_card_events_on_external_id    (external_id) UNIQUE
#  index_card_events_on_merchant_id    (merchant_id)
#  index_card_events_on_trace_id       (trace_id)
#  index_card_events_on_tran_event_id  (tran_event_id)
#  index_card_events_on_tran_id        (tran_id)
#
require 'rails_helper'

RSpec.describe CardEvent, type: :model do
  subject { create :card_event }

  describe '#merchant_location' do
    context 'when merchant is blank' do
      it 'is nil' do
        expect(subject.merchant_location).to be_nil
      end
    end

    context 'when merchant exists' do
      subject do
        create :card_event,
               merchant:
                 create(
                   :merchant,
                   city: 'New Bork',
                   state: 'NJ',
                   postal_code: '12345'
                 )
      end

      it 'is a string representation of the merchant location' do
        expect(subject.merchant_location).to eq 'New Bork, NJ 12345 US'
      end
    end
  end
end
