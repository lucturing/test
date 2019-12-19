# == Schema Information
#
# Table name: accounts
#
#  id                     :bigint           not null, primary key
#  cip                    :string
#  galileo_account_number :integer          not null
#  pmt_ref_no             :string           not null
#  created_at             :datetime         not null
#  updated_at             :datetime         not null
#  account_application_id :integer          not null
#  product_id             :integer          not null
#  user_id                :integer          not null
#
# Indexes
#
#  index_accounts_on_account_application_id  (account_application_id)
#  index_accounts_on_galileo_account_number  (galileo_account_number)
#  index_accounts_on_user_id                 (user_id)
#

FactoryBot.define do
  factory :account do
    user_id { "" }
    pmt_ref_no { "" }
    product_id { "" }
    galileo_account_number { "" }
    cip { "MyString" }
  end
end
