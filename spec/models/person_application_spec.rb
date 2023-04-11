# == Schema Information
#
# Table name: person_applications
#
#  id                     :bigint           not null, primary key
#  awaiting_documentation :boolean          default(FALSE)
#  bank_client            :string           default("miser"), not null
#  initial_kyc_status     :string
#  invalidated_at         :datetime
#  kyc_model              :string           default("tp_alloy"), not null
#  kyc_status             :string
#  kyced_at               :datetime
#  submitted_at           :datetime
#  created_at             :datetime         not null
#  updated_at             :datetime         not null
#  evaluation_id          :string
#  external_id            :string
#  user_id                :integer          not null
#
# Indexes
#
#  index_person_applications_on_awaiting_documentation  (awaiting_documentation)
#  index_person_applications_on_evaluation_id           (evaluation_id) UNIQUE
#  index_person_applications_on_external_id             (external_id)
#  index_person_applications_on_kyc_status              (kyc_status)
#  index_person_applications_on_user_id                 (user_id)
#
require 'rails_helper'

RSpec.describe PersonApplication, type: :model do
  describe '.approved' do
    let!(:approved_pa) { create :person_application }
    let!(:other_approved_pa) { create :person_application }
    let!(:approved_but_partner_rejected) { create :person_application }
    let!(:rejected_pa) { create :person_application }
    let!(:manual_review_pa) { create :person_application }
    let!(:unsubmitted_pa) { create :person_application }

    let!(:approved_kyc_result) do
      create :kyc_datum,
             :approved,
             person_application: approved_but_partner_rejected
    end

    let!(:approved) do
      create :account_application,
             status: 'approved',
             person_application_ids: [approved_pa.id, other_approved_pa.id]
    end
    let!(:rejected) do
      create :account_application,
             status: 'rejected',
             person_application_ids: [
               rejected_pa.id,
               approved_but_partner_rejected.id
             ]
    end
    let!(:manual_review) do
      create :account_application,
             status: 'manual_review',
             person_application_ids: [manual_review_pa.id]
    end

    it 'returns person applications associated with an approved account app or kyc data' do
      expect(described_class.approved).to contain_exactly(
        approved_pa,
        other_approved_pa,
        approved_but_partner_rejected
      )
    end
  end
end
