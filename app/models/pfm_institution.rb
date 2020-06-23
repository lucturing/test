# == Schema Information
#
# Table name: institutions
#
#  id                                   :bigint           not null, primary key
#  country_codes                        :text             default([]), is an Array
#  has_mfa                              :boolean          default(FALSE)
#  item_login_status                    :string
#  item_login_status_changed_at         :datetime
#  link_session_ids                     :text             default([]), is an Array
#  logo_base64                          :text
#  mfa_code_type                        :string
#  name                                 :string           not null
#  primary_color                        :string
#  products                             :text             default([]), is an Array
#  routing_numbers                      :text             default([]), is an Array
#  transaction_update_status            :string
#  transaction_update_status_changed_at :datetime
#  url                                  :text
#  created_at                           :datetime         not null
#  updated_at                           :datetime         not null
#  plaid_id                             :string
#
# Indexes
#
#  index_institutions_on_name      (name)
#  index_institutions_on_plaid_id  (plaid_id)
#
class PfmInstitution < PfmBase
  self.table_name = 'institutions'
end
