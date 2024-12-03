# == Schema Information
#
# Table name: person_applications
#
#  id                     :bigint           not null, primary key
#  awaiting_documentation :boolean          default(FALSE)
#  bank_client            :string           default("miser"), not null
#  initial_kyc_status     :string
#  invalidated_at         :datetime
#  kyc_entity_token       :string
#  kyc_evaluation_token   :string
#  kyc_journey_status     :string
#  kyc_journey_token      :string
#  kyc_model              :string           default("tp_alloy"), not null
#  kyc_required           :boolean          default(TRUE)
#  kyc_status             :string
#  kyced_at               :datetime
#  submitted_at           :datetime
#  submitted_payload      :jsonb            not null
#  user_type              :string           default("User"), not null
#  created_at             :datetime         not null
#  updated_at             :datetime         not null
#  external_id            :string
#  identity_id            :string
#  kyced_parent_id        :integer
#  user_id                :integer          not null
#
# Indexes
#
#  index_person_applications_on_awaiting_documentation  (awaiting_documentation)
#  index_person_applications_on_external_id             (external_id)
#  index_person_applications_on_identity_id             (identity_id)
#  index_person_applications_on_kyc_entity_token        (kyc_entity_token)
#  index_person_applications_on_kyc_evaluation_token    (kyc_evaluation_token) UNIQUE
#  index_person_applications_on_kyc_journey_token       (kyc_journey_token)
#  index_person_applications_on_kyc_status              (kyc_status)
#  index_person_applications_on_user_id_and_user_type   (user_id,user_type)
#
require 'rails_helper'

RSpec.describe PersonApplication, type: :model do
  describe '#unset_kyc_required' do
    let(:pa) { create(:person_application, kyc_status: nil) }

    it 'changes the requirement when the status moves to approved' do
      expect(pa.kyc_required).to eq true
      pa.update(kyc_status: PersonApplication::APPROVED_STATUS)
      expect(pa.kyc_required).to eq false
    end

    it 'doesnt unset the requirement when the status hits a different one' do
      expect(pa.kyc_required).to eq true
      pa.update(kyc_status: PersonApplication::MANUAL_REVIEW_STATUS)
      expect(pa.kyc_required).to eq true
    end
  end
end
