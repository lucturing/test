# == Schema Information
#
# Table name: kyc_data
#
#  id                    :bigint           not null, primary key
#  alloy                 :jsonb
#  alloy_full            :jsonb
#  apply_true            :string
#  external_created_at   :datetime
#  external_updated_at   :datetime
#  middesk               :jsonb
#  middesk_full          :jsonb
#  outcome               :string
#  outcome_reasons       :text             default([]), is an Array
#  created_at            :datetime         not null
#  updated_at            :datetime         not null
#  external_id           :string
#  object_id             :string
#  person_application_id :integer
#
# Indexes
#
#  index_kyc_data_on_external_id            (external_id) UNIQUE
#  index_kyc_data_on_object_id              (object_id) UNIQUE
#  index_kyc_data_on_person_application_id  (person_application_id)
#
require 'rails_helper'

RSpec.describe KycDatum, type: :model do
  let(:kyc_datum) { create :kyc_datum }

  describe '#manual_review?' do
    it 'is true if outcome is manual review' do
      kyc_datum.update(outcome: 'Manual Review')
      expect(kyc_datum.manual_review?).to be true
    end

    it 'is false if outcome is not manual review' do
      expect(kyc_datum.manual_review?).to be false
      kyc_datum.update(outcome: 'Approved')
      expect(kyc_datum.manual_review?).to be false
    end
  end
end
