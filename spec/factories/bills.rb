# == Schema Information
#
# Table name: bills
#
#  id                   :bigint           not null, primary key
#  amount_in_cents      :integer          not null
#  auto_pay_enabled_at  :datetime
#  day_one              :integer          not null
#  day_two              :integer
#  deleted_at           :datetime
#  frequency            :string           not null
#  month_one            :integer
#  month_two            :integer
#  name                 :string           not null
#  created_at           :datetime         not null
#  updated_at           :datetime         not null
#  bill_counterparty_id :integer
#  creator_id           :integer          not null
#  deleter_id           :integer
#
# Indexes
#
#  index_bills_on_auto_pay_enabled_at   (auto_pay_enabled_at)
#  index_bills_on_bill_counterparty_id  (bill_counterparty_id)
#
FactoryBot.define do
  factory :bill do
    name { "MyString" }
    amount_in_cents { 1 }
    day_one { 1 }
    day_two { 1 }
    deleted_at { "2020-12-31 11:12:36" }
    deleter_id { 1 }
    frequency { "MyString" }
    month_one { 1 }
    month_two { 1 }
    creator_id { 1 }
    bill_counterparty_id { 1 }
    auto_pay_enabled_at { "2020-12-31 11:12:36" }
  end
end
