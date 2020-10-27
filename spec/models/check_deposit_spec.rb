# == Schema Information
#
# Table name: check_deposits
#
#  id                    :bigint           not null, primary key
#  amount_in_cents       :integer          not null
#  back_image_file_name  :string
#  front_image_file_name :string
#  memo                  :string
#  os_name               :string
#  os_version            :string
#  submitted_at          :datetime
#  to_type               :string           not null
#  created_at            :datetime         not null
#  updated_at            :datetime         not null
#  back_tp_file_id       :string
#  creator_id            :integer          not null
#  front_tp_file_id      :string
#  to_id                 :integer          not null
#  tp_id                 :string
#
# Indexes
#
#  index_check_deposits_on_creator_id         (creator_id)
#  index_check_deposits_on_to_id_and_to_type  (to_id,to_type)
#  index_check_deposits_on_tp_id              (tp_id) UNIQUE
#
require 'rails_helper'

RSpec.describe CheckDeposit, type: :model do
  pending "add some examples to (or delete) #{__FILE__}"
end
