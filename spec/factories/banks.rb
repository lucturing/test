# == Schema Information
#
# Table name: banks
#
#  id               :bigint           not null, primary key
#  city             :string
#  client_code      :string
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
FactoryBot.define do
  factory :bank do
    client_code { 'fbo' }
    name { 'Zeta' }
    full_name { 'Zeta Bank' }
    street_address_1 { '123 Something St' }
    street_address_2 { 'Apt 2' }
    city { 'Somewhere' }
    state_abbr { 'Las Vegas' }
    postal_code { '11234' }
    physical_cards { true }
    virtual_cards { true }
    wires { true }
    mrdc { true }
  end
end
