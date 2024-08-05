# == Schema Information
#
# Table name: paycheck_streams
#
#  id                   :bigint           not null, primary key
#  archived_at          :datetime
#  company_desc         :string           not null
#  company_name         :string
#  day_one              :integer          not null
#  day_two              :integer
#  first_occurrence_at  :date             not null
#  frequency            :string           not null
#  last_occurrence_at   :date             not null
#  name                 :string           not null
#  created_at           :datetime         not null
#  updated_at           :datetime         not null
#  account_id           :bigint           not null
#  company_external_id  :string           not null
#  owner_id             :bigint
#  recurring_deposit_id :bigint
#
# Indexes
#
#  index_paycheck_streams_on_account_id                          (account_id)
#  index_paycheck_streams_on_archived_at                         (archived_at)
#  index_paycheck_streams_on_company_id_and_name_and_account_id  (company_external_id,name,account_id) UNIQUE
#  index_paycheck_streams_on_owner_id                            (owner_id)
#  index_paycheck_streams_on_recurring_deposit_id                (recurring_deposit_id)
#
class PaycheckStream < ApplicationRecord
  belongs_to :account
  belongs_to :owner, class_name: 'User', optional: true
  belongs_to :recurring_deposit, optional: true

  has_many :incoming_ach_data

  scope :not_archived, -> { where(archived_at: nil) }

  validates_presence_of :account_id,
                        :name,
                        :company_desc,
                        :frequency,
                        :day_one,
                        :first_occurrence_at,
                        :last_occurrence_at
end
