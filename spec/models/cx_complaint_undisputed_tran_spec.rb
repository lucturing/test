# == Schema Information
#
# Table name: cx_complaint_undisputed_trans
#
#  id              :bigint           not null, primary key
#  created_at      :datetime         not null
#  updated_at      :datetime         not null
#  cx_complaint_id :bigint           not null
#  tran_id         :bigint           not null
#
# Indexes
#
#  index_cx_complaint_undisputed_trans_on_cx_complaint_id  (cx_complaint_id)
#  index_cx_complaint_undisputed_trans_on_tran_id          (tran_id)
#
require 'rails_helper'

RSpec.describe CxComplaintUndisputedTran, type: :model do
  pending "add some examples to (or delete) #{__FILE__}"
end
