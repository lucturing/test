# == Schema Information
#
# Table name: data_sharing_opt_ins
#
#  id                   :bigint           not null, primary key
#  integration_metadata :jsonb            not null
#  last_update_at       :datetime
#  opted_in_at          :datetime
#  opted_out_at         :datetime
#  partner              :string
#  created_at           :datetime         not null
#  updated_at           :datetime         not null
#  external_id          :string
#  user_id              :bigint
#
# Indexes
#
#  index_data_sharing_opt_ins_on_user_id              (user_id)
#  index_data_sharing_opt_ins_on_user_id_and_partner  (user_id,partner) UNIQUE
#
class DataSharingOptIn < ApplicationRecord
  AFFIRM = 'affirm'

  belongs_to :user

  enum partner: { affirm: AFFIRM }

  def state
    integration_metadata.fetch(:state, Affirm::Status::NEEDS_CREATION)
  end
end
