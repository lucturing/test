# == Schema Information
#
# Table name: companions
#
#  id                       :bigint           not null, primary key
#  city                     :string           not null
#  date_of_birth            :date             not null
#  deleted_at               :datetime
#  deleter_type             :string
#  email                    :string           not null
#  first_name               :string           not null
#  last_name                :string           not null
#  mailing_city             :string           not null
#  mailing_state            :string           not null
#  mailing_street_address_1 :string           not null
#  mailing_street_address_2 :string
#  mailing_zipcode          :string           not null
#  phone_number             :string           not null
#  ssn_last_4               :string
#  ssn_token                :string
#  state                    :string           not null
#  street_address_1         :string           not null
#  street_address_2         :string
#  zipcode                  :string           not null
#  created_at               :datetime         not null
#  updated_at               :datetime         not null
#  account_id               :integer          not null
#  deleter_id               :integer
#  external_id              :string
#  host_user_id             :integer          not null
#  identity_id              :string           not null
#
# Indexes
#
#  index_companions_on_account_id              (account_id)
#  index_companions_on_deleted_at              (deleted_at)
#  index_companions_on_email_and_phone_number  (email,phone_number)
#  index_companions_on_external_id             (external_id)
#  index_companions_on_identity_id             (identity_id)
#
require 'rails_helper'

RSpec.describe Companion, type: :model do
  pending "add some examples to (or delete) #{__FILE__}"
end
