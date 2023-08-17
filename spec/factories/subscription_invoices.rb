# == Schema Information
#
# Table name: subscription_invoices
#
#  id                         :bigint           not null, primary key
#  amount_in_cents            :integer
#  billing_cancelation_reason :string
#  billing_canceled_at        :datetime
#  billing_completed_at       :datetime
#  date_of_billing            :date
#  error_message              :string
#  refund_reason              :string
#  refunded_at                :datetime
#  status                     :string
#  created_at                 :datetime         not null
#  updated_at                 :datetime         not null
#  account_id                 :integer
#  refunder_id                :integer
#  subscription_id            :integer
#
# Indexes
#
#  index_subscription_invoices_on_account_id       (account_id)
#  index_subscription_invoices_on_date_of_billing  (date_of_billing)
#  index_subscription_invoices_on_status           (status)
#  index_subscription_invoices_on_subscription_id  (subscription_id)
#  uniq_invoice_dates                              (subscription_id,date_of_billing) UNIQUE
#
FactoryBot.define do
  factory :subscription_invoice do
    subscription_id { 1 }
    amount_in_cents { 1 }
    date_of_billing { "2023-06-26" }
    billing_completed_at { "2023-06-26 14:30:30" }
    status { "MyString" }
    account_id { 1 }
    billing_canceled_at { "2023-06-26 14:30:30" }
    billing_cancelation_reason { "MyString" }
    refunded_at { "2023-06-26 14:30:30" }
    refunder_id { 1 }
    refund_reason { "MyString" }
  end
end
