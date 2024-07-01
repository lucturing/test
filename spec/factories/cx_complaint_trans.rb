# == Schema Information
#
# Table name: cx_complaint_trans
#
#  id              :bigint           not null, primary key
#  relation_type   :string           default("submitted_for_chargeback"), not null
#  created_at      :datetime         not null
#  updated_at      :datetime         not null
#  cx_complaint_id :integer          not null
#  dispute_id      :string
#  tran_id         :integer          not null
#
# Indexes
#
#  index_cx_complaint_trans_on_complaint_tran_and_relation_type  (cx_complaint_id,tran_id,relation_type) UNIQUE
#  index_cx_complaint_trans_on_cx_complaint_id                   (cx_complaint_id)
#  index_cx_complaint_trans_on_tran_id                           (tran_id)
#
FactoryBot.define do
  factory :cx_complaint_tran do
    transaction { create(:tran) }
  end
end
