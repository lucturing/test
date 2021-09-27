# == Schema Information
#
# Table name: banks
#
#  id               :bigint           not null, primary key
#  bank_client      :string
#  billpay_ach      :boolean          default(FALSE), not null
#  billpay_check    :boolean          default(FALSE), not null
#  city             :string
#  full_name        :string
#  mrdc             :boolean          default(FALSE), not null
#  name             :string
#  physical_cards   :boolean          default(FALSE), not null
#  postal_code      :string
#  state_abbr       :string
#  street_address_1 :string
#  street_address_2 :string
#  virtual_cards    :boolean          default(FALSE), not null
#  wires            :boolean          default(FALSE), not null
#  created_at       :datetime         not null
#  updated_at       :datetime         not null
#
# Indexes
#
#  index_banks_on_bank_client  (bank_client) UNIQUE
#
require 'rails_helper'

RSpec.describe Bank, type: :model do
  pending "add some examples to (or delete) #{__FILE__}"
end
