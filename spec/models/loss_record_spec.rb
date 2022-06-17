# == Schema Information
#
# Table name: loss_records
#
#  id            :bigint           not null, primary key
#  category      :string           not null
#  loss_in_cents :integer          not null
#  created_at    :datetime         not null
#  updated_at    :datetime         not null
#  account_id    :bigint
#
# Indexes
#
#  index_loss_records_on_account_id               (account_id)
#  index_loss_records_on_category                 (category)
#  index_loss_records_on_category_and_account_id  (category,account_id) UNIQUE
#
require 'rails_helper'

RSpec.describe LossRecord, type: :model do
  pending "add some examples to (or delete) #{__FILE__}"
end
