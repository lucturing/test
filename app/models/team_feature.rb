# == Schema Information
#
# Table name: features
#
#  id          :bigint           not null, primary key
#  description :string
#  name        :string
#  type        :string           default("UserFeature"), not null
#  created_at  :datetime         not null
#  updated_at  :datetime         not null
#
# Indexes
#
#  index_features_on_name  (name) UNIQUE
#
class TeamFeature < Feature
  SMART_BILLS = 'smart_bills'
  PAYCHECK_AUTOMATION = 'paycheck_automation'
  MULTI_DISBURSEMENT_TRANSFERS = 'multi_disbursement_transfers'

  enum name: {
         smart_bills: SMART_BILLS,
         paycheck_automation: PAYCHECK_AUTOMATION,
         multi_disbursement_transfers: MULTI_DISBURSEMENT_TRANSFERS
       }
end
