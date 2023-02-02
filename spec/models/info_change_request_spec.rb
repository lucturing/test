# == Schema Information
#
# Table name: info_change_requests
#
#  id                       :bigint           not null, primary key
#  admin_note               :string
#  apply_to                 :text             default([]), not null, is an Array
#  approved_at              :datetime
#  city                     :string
#  date_of_birth            :date
#  legal_first_name         :string
#  mailing_city             :string
#  mailing_state            :string
#  mailing_street_address_1 :string
#  mailing_street_address_2 :string
#  mailing_zipcode          :string
#  reminder_sent_at         :datetime
#  ssn_last_4               :string
#  ssn_token                :string
#  state                    :string
#  status                   :string           default("pending"), not null
#  street_address_1         :string
#  street_address_2         :string
#  zipcode                  :string
#  created_at               :datetime         not null
#  updated_at               :datetime         not null
#  approved_by_id           :bigint
#  user_id                  :bigint           not null
#
# Indexes
#
#  index_info_change_requests_on_approved_by_id  (approved_by_id)
#  index_info_change_requests_on_user_id         (user_id)
#
require 'rails_helper'

RSpec.describe InfoChangeRequest, type: :model do
  pending "add some examples to (or delete) #{__FILE__}"
end
