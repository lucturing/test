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
#  original_date_of_billing   :date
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
require 'rails_helper'

RSpec.describe SubscriptionInvoice, type: :model do
  pending "add some examples to (or delete) #{__FILE__}"
end
