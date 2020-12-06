# == Schema Information
#
# Table name: bill_counterparties
#
#  id                  :bigint           not null, primary key
#  bill_account_number :string
#  city                :string           not null
#  deleted_at          :datetime
#  deleter_type        :string
#  name                :string           not null
#  state               :string           not null
#  street_address_1    :string           not null
#  street_address_2    :string
#  tp_registered_at    :datetime
#  zipcode             :string           not null
#  created_at          :datetime         not null
#  updated_at          :datetime         not null
#  account_id          :integer          not null
#  creator_id          :integer          not null
#  deleter_id          :integer
#  tp_id               :string
#
# Indexes
#
#  index_bill_counterparties_on_account_id  (account_id)
#  index_bill_counterparties_on_deleted_at  (deleted_at)
#  index_bill_counterparties_on_tp_id       (tp_id)
#
FactoryBot.define do
  factory :bill_counterparty do
    account_id { 1 }
    creator_id { 1 }
    street_address_1 { "MyString" }
    street_address_2 { "MyString" }
    city { "MyString" }
    state { "MyString" }
    zipcode { "MyString" }
    bill_account_number { "MyString" }
    name { "MyString" }
    tp_id { "MyString" }
    deleter_id { 1 }
    deleter_type { "MyString" }
    deleted_at { "2020-12-06 14:56:36" }
  end
end
