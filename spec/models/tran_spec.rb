# == Schema Information
#
# Table name: trans
#
#  id              :bigint           not null, primary key
#  activity_type   :string
#  amount_in_cents :integer          not null
#  description     :string
#  name            :string           not null
#  occurred_at     :datetime
#  pending         :boolean          default(FALSE)
#  created_at      :datetime         not null
#  updated_at      :datetime         not null
#  account_id      :integer          not null
#  gal_id          :string           not null
#
# Indexes
#
#  index_trans_on_account_id   (account_id)
#  index_trans_on_gal_id       (gal_id) UNIQUE
#  index_trans_on_occurred_at  (occurred_at)
#  index_trans_on_pending      (pending)
#

require 'rails_helper'

RSpec.describe Tran, type: :model do
  pending "add some examples to (or delete) #{__FILE__}"
end
