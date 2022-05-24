# == Schema Information
#
# Table name: cx_complaint_trans
#
#  id              :bigint           not null, primary key
#  created_at      :datetime         not null
#  updated_at      :datetime         not null
#  cx_complaint_id :integer          not null
#  tran_id         :integer          not null
#
# Indexes
#
#  index_cx_complaint_trans_on_cx_complaint_id  (cx_complaint_id)
#  index_cx_complaint_trans_on_tran_id          (tran_id)
#
class CxComplaintTran < ApplicationRecord
  belongs_to :cx_complaint
  belongs_to :tran
end
