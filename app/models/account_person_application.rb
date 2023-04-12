# == Schema Information
#
# Table name: account_person_applications
#
#  id                     :bigint           not null, primary key
#  created_at             :datetime         not null
#  updated_at             :datetime         not null
#  account_application_id :integer          not null
#  person_application_id  :integer          not null
#
# Indexes
#
#  index_account_person_applications_on_account_application_id  (account_application_id)
#  index_account_person_applications_on_person_application_id   (person_application_id)
#  unique_person_for_application                                (account_application_id,person_application_id) UNIQUE
#
class AccountPersonApplication < ApplicationRecord
  belongs_to :person_application
  belongs_to :account_application

  validates_presence_of :person_application_id, :account_application_id
end
