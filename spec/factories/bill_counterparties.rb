# == Schema Information
#
# Table name: bill_counterparties
#
#  id                       :bigint           not null, primary key
#  city                     :string
#  deleted_at               :datetime
#  deleter_type             :string
#  merchant_code            :string
<<<<<<< HEAD
#  name                     :string           not null
#  payment_method           :string           default("check"), not null
=======
#  name                     :string
#  payment_method           :string           default("tracked"), not null
>>>>>>> 588170cc95b05a967c2ef3515e5c2db55d32f09d
#  requested_payment_method :string
#  state                    :string
#  street_address_1         :string
#  street_address_2         :string
#  tp_registered_at         :datetime
#  zipcode                  :string
#  created_at               :datetime         not null
#  updated_at               :datetime         not null
#  account_id               :integer          not null
#  creator_id               :integer          not null
#  deleter_id               :integer
#  external_account_id      :string
#  tp_id                    :string
#
# Indexes
#
#  index_bill_counterparties_on_account_id      (account_id)
#  index_bill_counterparties_on_deleted_at      (deleted_at)
#  index_bill_counterparties_on_payment_method  (payment_method)
#  index_bill_counterparties_on_tp_id           (tp_id)
#
FactoryBot.define do
  factory :bill_counterparty do
    name { 'My Bill' }
  end
end
